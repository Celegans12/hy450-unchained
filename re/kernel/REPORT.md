# HY450 kernel and vendor drivers: offline RE (July build, 5.4.99-00047 #539), 2026-12-01

[C] = confirmed from code or binaries. [I] = inferred.

Sources:
- vmlinux (DWARF, read with gdb and objdump)
- july.config
- vendor_a modules, rc files and ueventd.rc
- sepolicy CIL
- sunxi.dts

Scripts and raw outputs are in this folder. Key files:
- dis_prj_motor_mips.txt, gdb_prj.txt, gdb_2.txt
- july.config, nm.txt
- 11_perms.txt, 13_env.txt
- 15_se.txt, 16_se_allow.txt, 17_se_apps.txt
- 19_memdevs.txt, 21_opp.txt, 23_mmaps.txt

## Top three findings
- **Four 0777 device nodes give access to all physical RAM**, the same as /dev/mem: /dev/hidtvreg, /dev/sunxi_memremap, /dev/cpu_comm and /dev/demux.
  - SELinux grants priv_app, the audio HAL (which hosts the LAN :14035 console), tvserver and the graphics HALs.
- **bl_duty** is a NULL dereference, and `panic_on_oops=1` turns it into a reboot. **Writing bl_duty crashes too.**
- **CPU/GPU throttling only starts at 105 °C.** Nothing is bound to the 80 °C trip. The trip is writable at runtime by root.

## 1. Vendor drivers
- **prj class**, built-in, drivers/misc/pwm_fan/pwm_fan.c:
  - `prj_class_attrs[18]`, all 0777 [C].
  - `blid` shows bl_nums and `fanid` shows num_pwms. Both are counts, not the selected index [C].
- **bl_duty_read** @c05d86d4 reads `bls[report_bl_id].current_duty` [C].
  - The DT has no backlights, so bl_nums=0 and `bls` is NULL. The read oopses.
  - init.rc:41 sets panic_on_oops 1, and PANIC_TIMEOUT=5 reboots.
  - `bl_update_status` also indexes the NULL `bld[]`, so writes crash as well.
- **Missing bounds checks:** `bl_id_write`/`fan_id_write` store any value [C].
  - `speedlevel_write` then indexes `pd[report_id]` out of bounds and writes `fans+52*id+12`.
  - The duty clamp is signed, so negatives pass.
  - Result: a near-arbitrary kernel write, but root only, because of SELinux [I].
- **fan2power=0** cuts PB5 (fan AND lamp) [C]. **Correction 2026-12-02 [C, fan2_power_write/fan_io_status_read disassembly]:** the write also sets a flag (data+500) that makes the tach watchdog skip its low-RPM count, so switching the line off does NOT power the unit off. The watchdog only fires (kernel_power_off, or a FAN_STATE=RPM_ERR uevent when data+504=1) when the fan should run but reads under its minimum RPM for more than the threshold count. There is still no NTC, so a stalled fan is the only thermal shutdown trigger. The vendor screen-off screensaver uses exactly this write (see wiki/reverse-engineering.md).
- **gpios store** can toggle cam_usb, usb_en, the power/status LEDs and boot_complete [C]. The driver also writes /sdcard/error.txt from the kernel.
- **Focus motor** (gpio-motor/motor-control.c) [C]:
  - motor_ctrl is 666, set by init.input.rc.
  - Commands 1 and 2 respect the PH14 end-stop. Commands 8 and 9 clear the limit flag.
  - motor_ctrl_no_limit and motor_ctrl_time skip the limiter.
  - Delays and steps are unbounded. motor_limit_store is a no-op.
- **mipsloader:** mmap is bounds-checked; the ioctls reset or power down the MIPS [C].
- **tvtop:** enable attributes only. backlight.ko is unused [I].
- **No kernel lamp-current or eco interface.** That lives in the MIPS firmware, reached via cpu_comm/tvserver [I].
- **Sensors:**
  - prj343x attributes are 0777.
  - stk83xx: `send` 0220 (raw register write), `recv` 0664, `angle_set` and `sc7a20_reset` 0666 [C].
- **Debug interfaces:**
  - sunxi_dump_reg dump/write (physical registers, root).
  - acx00 codec registers.
  - dbgserver: a root TCP debug server started by persist.vendor.dbgserver=1, which only vendor_init can set [C].

## 2. Reachability
- /sys/class/prj is labelled `sysfs`, and the plat neverallow blocks app writes. ~~So the prj and motor bugs are root DoS / kernel-write issues, not app exploits [I].~~ **Correction 2026-12-02: SELinux is permissive, so only file modes protect these nodes.** The 0777 prj/motor nodes and the 0777/0666 /dev nodes below are reachable by ANY app, including untrusted apps. Module v1.2 already chmods prj; the /dev nodes need `lock_nodes`.

| Node | Issue | Who has access (SELinux) |
|---|---|---|
| /dev/hidtvreg 0777 | mmap of user pgoff via remap_pfn_range; ioctl 0x1700 reads any physical address = **/dev/mem** [C] | dtv_device: **priv_app**, hal_audio_default, tvserver, hal_btvserver, dbgserver |
| /dev/sunxi_memremap 0777 | ioctl remaps a user-supplied physical address [C] | dtv_device |
| /dev/cpu_comm 0777 | unbounded pgoff mmap [C] | graphics_device: composer, tvserver, light/cec |
| /dev/demux 0777 | fixed PFN 0xf6110, user length [I] | dtv_device |
| /dev/block/mmcblk0 **0666** (vendor ueventd) | raw eMMC | root_block_device: mediaserver, widevine, composer, tv_input, tvserver |
| /dev/sunxi_smc 0666 | secure-monitor register access | mediaserver |
| /dev/mali0 0666 | Mali kbase r20p0 | all apps |
| /dev/i2c-* | i2c_device granted to system_app/platform_app (test key) | only i2c-1 (accelerometer) is enabled |

- **Escalation chain [I]:** a memory bug in the :14035 console (hal_audio_default) gives physical RAM access, because that domain has dtv_device.

## 3. Security config
- **SELinux:**
  - SELINUX_DEVELOP=y. vendor_boot passes androidboot.selinux=permissive.
  - ~~The user-build init ignores that and enforces [I, strong].~~ **Wrong (measured 2026-12-02): `getenforce` = Permissive, `ro.boot.selinux=permissive`.** The whole system runs permissive; SELinux denies nothing. ~116 would-be denials in the first 8 minutes from system_server, tvserver, the composer, the audio HAL, init (/oem) etc. (device-audit/selinux-check.txt), so enforcing would break vendor services.
- **Modules and memory:** MODULE_SIG off; MODVERSIONS on; DEVMEM off (moot); STRICT_KERNEL_RWX on.
- **Introspection:** KALLSYMS_ALL, BPF_SYSCALL and BPF_JIT on. USERFAULTFD and USER_NS off.
- **Not set:** SLAB_FREELIST hardening, INIT_ON_*, FORTIFY_SOURCE, DMESG_RESTRICT.
- **Other:** IO_URING and KEXEC on.
- **New in July:** per-task stack protector.
- **CVEs likely reachable by apps:**
  - Mali r20p0: CVE-2021-28663, -28664, CVE-2022-38181, CVE-2023-4211 [I-high].
  - CVE-2021-0920 [I-high].
  - CVE-2024-36971 [I].
- **Over USB:** CVE-2024-53104, -53197, -50302 [I].
- **Not reachable:** CVE-2021-22555, CVE-2022-0185, Dirty Pipe.

## 4. Performance and thermal
- **Cooling bindings:** the CPU zone binds cpufreq and GPU cooling only to trip@1 = 105 °C. The 80 °C trip has no binding, gpu_thermal_zone has no trips, and critical is 115 °C [C].
  - THERMAL_WRITABLE_TRIPS=y, so the trip can be lowered at runtime.
- **CPU OPPs** [C]:
  - 672/792 MHz at 0.90 V, 1008 MHz at 0.94 V, 1200 MHz at 1.00 V, 1392 MHz at 1.10 V.
  - 1512 MHz voltage depends on the bin.
  - A 1.2 GHz cap avoids the high-voltage OPPs [I].
- **GPU DVFS** is off (dvfs_status=0) [C].
- **Idle load sources:**
  - the stk IRQ storm (known)
  - the tach IRQ, ~80/s [I]
  - 1 s polling for fan and thermal
  - debug options: DEBUG_PREEMPT, SCHED_DEBUG, IOMMU_DEBUG, USB debug
  - "zztest" printks
- **Logging is light:** loglevel=4, no tracing.

## 5. Own modules / kernel
- **vermagic:** `5.4.99-00047-g6e7b40416978-dirty SMP preempt mod_unload modversions ARMv7 p2v8`.
  - 10,290 `__crc_*` symbols (module_layout=0x8547cf56), so a Module.symvers can be regenerated. IKHEADERS is available.
  - There is no `__stack_chk_guard`. Build with -fno-stack-protector or the per-task SSP plugin.
- **ftrace hot-patching:** register_ftrace_function and ftrace_set_filter_ip are exported (FTRACE_WITH_REGS). kallsyms_lookup_name is not exported, so pass addresses in as module parameters.
- **Boot:** AVB is not enforced.
  - Safe: vendor_boot cmdline changes.
  - Riskier: DT changes (base DTB in the boot package plus dtbo overlays). The recovery path is FEL.

## Opportunities (ranked by value and risk)
1. **service.sh: lock the physical-memory devices.**
   - chmod 0660 + chown system:media for hidtvreg, sunxi_memremap, cpu_comm and demux.
   - chmod 0600 the unused prj and motor nodes.
   - Then verify picture, keystone and casting.
   - High value, low risk.
2. **Thermal:** trip_point_1 → 90 °C and/or cap the CPU at 1.2–1.4 GHz. High value, low risk.
3. **Hot-fix .ko:** ftrace guards for the prj handlers, deny bl_duty, restrict mmap. Medium value, medium risk.
4. **cmdline:** drop selinux=permissive, add init_on_free=1. Medium value, low–medium risk.
5. **GPU DVFS** via dtbo. Low–medium value, medium risk.
6. **Mali r20p0:** cannot be fixed. Limit app installs.

## Do not touch
- **prj nodes:**
  - bl_duty (read or write)
  - blid/fanid followed by a speedlevel write
  - fan2power=0 (the device powers off)
  - gpios, CameraGpio
- **Focus motor:** motor_ctrl 8/9, motor_ctrl_no_limit, motor_ctrl_time, motor_step_delay.
- **stk83xx:** send/recv/reset/cali (0x17=0 freezes keystone).
- **Thermal:** emul_temp, raising trips, cooling_device cur_state, user_space policy.
- **Register debug:** sunxi_dump/acx00 write.
- **Devices:** /dev/hidtvreg, sunxi_memremap, cpu_comm, bufmem, demux, mipsloader, sunxi_smc, mmcblk0.
- **Property:** persist.vendor.dbgserver=1.
