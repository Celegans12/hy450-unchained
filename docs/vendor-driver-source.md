# Vendor kernel driver source recovery (started 2026-12-02)

Goal (user, 2026-12-02): reverse-engineer the built-in Allwinner drivers of the stock kernel so we have source
to work from. Work dir: `re/vendor-drivers/` (scripts `01..19`, outputs in `out/`).

## Key facts [C]
- The stock kernel ELF `~/ota-work/apctv/vmx/vmlinux` (5.4.99-00047, #539, 2025-07-31 19:47 CST = our build
  Projector.20250731) is **unstripped with full DWARF**: 157 MB `.debug_info`, `.debug_line`, 55,413 text symbols.
  So every function has its real name, source file, start line, parameter names/types; every global/static has
  its type and initial value; all structs are known.
- Vendor build tree: `/home/hotack/.../Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4` (Allwinner "longan"
  BSP, on Android common kernel android11-5.4).
- 2,336 compile units. **136 vendor files** (113 added + 23 sunxi files that replace a mainline name), holding
  **2,121 functions** and **1,978 globals/tables** (`out/cu_vendor_set.txt`, `out/vendor_funcs.tsv`,
  `out/vendor_data.tsv`).
- `/sys/class/prj` (fan, speedlevel, bl_duty, blid, fanid...) lives in `drivers/misc/pwm_fan/pwm_fan.c`
  (101 functions/globals). Motor: `drivers/misc/gpio-motor/motor-control.c`. Display MIPS loader:
  `drivers/misc/sunxi-tvutils/mipsloader.c`. The display/decoder (`tv_decoder_display`), cedar VE and
  google VE are loadable modules, not built in (no DWARF).

## Public source match (scored by DWARF function lines, `19_score.py`, `out/bsp_score.txt`)
Public longan 5.4.61 trees carry the sun50iw12 files [S agent search 2026-12-02]:
`github.com/GammaKinematics/sunxi_kernel` (abfe049, 2025-06-18) and `github.com/Noooooob233/tina-d1-linux-5.4`
(2dc38b8, 2022-05-13); sparse clones in WSL `~/tools/bsp/{gk,d1}` (read/diff only). No public H713/TV303 SDK.
Newer 5.15+ BSP with sun50iw12 bits: `github.com/radxa/allwinner-bsp` (cubie-aiot-v1.4.6, 2026-04-24) - has
`drivers/video/sunxi/dec` (= tv_decoder_display), cedar-ve, google-ve, twi-sunxi, owa.

Result for the 136 files (macro-generated symbols ignored):
- **40 line-exact + 42 same code, shifted lines** -> public file is the vendor source (+ small 5.4.61->2025 edits).
- **21 partial/weak** -> public base + vendor additions. Notable vendor-only code: ccu-sun50iw12 tables
  (largely macro arg names, likely near-exact), sun50iw12-codec debug sysfs + `sunxi_codec_adc_route_enable`,
  motor-control queue (`EnQueue/DeQueue...`), mipsloader probe/reset/powerdown/panelparam,
  `sun50i_tv303_ths_calibrate`, pinctrl suspend/resume, sunxi-keyboard power-key path, sunxi-ir-dev, smc ioctl.
- **32 none**: 6 are Android common kernel files (ion, dm-bow, f_accessory, f_audio_source, wakeup_reason,
  xt_quota2; public in AOSP `kernel/common` android11-5.4). Truly unpublished: **pwm_fan.c (prj)**,
  gsensor_platform + stk83xx/kxtj3/lsm6dsr/lsm6dsv/icm4260x sensor drivers (stk83xx is Sensortek's, a sibling
  copy is in `sam-yangjj/tina-v821-v1.3-bsp`), sunxi_tvsystem_iommu_driver, sunxi-remap, ccu-sun50iw12-rtc,
  twi-sunxi, sunxi-owa, ntp8918 (amp; mainline ASoC driver documents the chip), virtual_power.

## Recovered so far
- `out/data/<file>.txt`: every global/static of each vendor file printed with its DWARF type and initial value
  (gdb), e.g. all 185 clock definitions of ccu-sun50iw12 with offsets/shifts/widths. 131 files, 0 unresolved.
- `out/gdb/functions.txt`: all prototypes with file:line.
- Decompilation: Ghidra 12.2 (official, SHA-256 checked) + local OpenJDK 25 in WSL `~/tools`; project
  `~/tools/ghproj/hy450`; script `ghidra/DecompileByFile.java` writes one `.c` per vendor file.
  **Done 2026-12-02: `re/vendor-drivers/src-decompiled/`, 135 files, 2,121/2,121 functions** in vendor line order
  (e.g. pwm_fan.c 64 functions incl. probe, all prj sysfs handlers).
  - Two traps on this ARM32 ftrace kernel, both fixed: (1) the "Non-Returning Functions - Discovered" analyzer
    marks `__gnu_mcount_nc` noreturn and cuts every body after the first line -> disabled via pre-script
    `ghidra/NoDiscoveredNoReturn.java` (import `10_ghidra_import.sh`); (2) the mcount call makes the decompiler
    treat r0-r3/lr as clobbered -> `DecompileByFile.java` NOPs the 41,160 `str lr,[sp,#-4]!; bl __gnu_mcount_nc`
    pairs in memory (project opened read-only). Remaining noise: ~341 `extraout_/unaff_` vars and literal-pool
    globals shown as `DAT_xxx` instead of symbol names.
  - Heap: Ghidra 12.2 reads `GHIDRA_HEADLESS_MAXMEM` (not `MAXMEM`); 15G needed (2G default ran out at 90 min).
    Full analysis ~45 min, decompile ~5 min.

## pwm_fan.c reconstructed (2026-12-02) [C]
`re/vendor-drivers/src-reconstructed/drivers/misc/pwm_fan/pwm_fan.c` (~1,250 lines): readable source of the
`/sys/class/prj` driver, behaviour identical to stock; vendor bugs kept and marked `VENDOR BUG:`.
- Built from: DWARF types/globals/initial values (`out/pwm_fan/types.txt`, `out/data/...pwm_fan.c.txt`), Ghidra
  decompile with literal pools resolved (`21_resolve.py` -> `pwm_fan.resolved.c`), and ARM disassembly for the
  tail-call functions, allocation sizes, string arguments and the fanid/blid readers (`23`-`28_*.sh`).
- **Verified:** compiles against our stock 5.4.99 kit (`mods/kernel/08_check.sh`); all 73 imported kernel
  symbols match the stock CRCs; `BUILD_BUG_ON`s pin `pwm_fan_data` (0x200) and all sub-structs to the DWARF
  offsets/sizes. Compile-only: do not load it on the device (the built-in driver owns the hardware and the
  "prj" class).
- Structure differs from stock in one way: the 1,000-line stock probe is split into `probe_fans/backlights/
  battery/switcher/ntc` helpers and the two ADC table parsers share one helper; logic and order are unchanged.

What the code shows about the HY450 (its DT node `fan`, compatible `pwm-fan`):
- **No temperature control in this driver:** `ntc_num = 0`, so the NTC loop (fan curve, HIGH_TEMP_MODE,
  TEMP_STATE=SHUTDOWN) never runs. fan0 (PWM0, 40 us period) runs `duty-array-policy1` by mode: modes 0-3 =
  75/75/100/100 %, mode 4 = dozing (backlights only), mode 5 = outputs untouched. Initial mode = cmdline
  `prj_mode=` (Reserve0). Matches the measured constant ~2440 rpm (hardware.md).
- **Fan stall guard:** tachometer on fan0 `fg-gpio` sampled every 1 s (rpm = pulses x 15); < 1000 rpm for
  > 8 s -> `record_exception(2)` (appends "fan error,shutdown" to `/sdcard/error.txt`, **every second** after
  that, counter never resets) and then: before boot-complete `kernel_power_off()`; after it only uevent
  `FAN_STATE=RPM_ERR`. `PhoneWindowManager` writes `boot_complete=1` to `/sys/class/prj/gpios` once
  `sys.boot_completed=1`, and turns the uevent into `com.htc.fanError`, whose receiver is disabled
  (roadmap item 3). Writing `fan2power=0` sets `bt_spk_mode`, which **disables the stall check**, and cuts the
  fan rail (PB5); `fan2power>=1` re-enables both.
- **bl_duty crash root cause:** the HY450 DT has no `bl_ids`, so `bls == NULL`; `bl_duty` read/write
  dereference `bls[report_bl_id]` -> NULL + 12*id + 8. (hy450fix returns ENODEV.)
- **Unchecked indexes:** `fanid`/`blid` writes store any number; `speedlevel` read/write, `name` and `bl_duty`
  then index `fans[]`, `pd[]`, `bls[]` with it (OOB kernel pointer use; hy450fix bounds-checks). Reading
  `fanid`/`blid` returns the **counts** (num_pwms / bl_nums), not the selected index.
- **`gpios` file (0777):** any app can toggle `usb_en_gpio`, `cam_usb_gpio`, `power_led_gpio`,
  `status_led_gpio`, or set `boot_complete`. `CameraGpio` drives the camera USB power.
- **Latent allocation bugs:** fans/bls/bat/switcher/ntc allocated with 4 bytes per element and gpio_desc with
  12 bytes for 32; harmless today only because ARM32 devres data is 64-byte aligned inside a 128-byte slab.
- [I] Battery disabled -> `bat->pwr_hold` stays 0 (not -1) -> the reboot notifier is registered and sets
  GPIO 0 high on halt/power-off (unrequested pin; likely a no-op).
- Timings at HZ=250: battery 2 s, NTC 5 s then 2 s, fan check 1 s, auto-exit-highlight 2 h (mode 2) / 20 h.

## Further reconstructions (2026-12-02), all in `re/vendor-drivers/src-reconstructed/` [C]
Compile-tested with `30_buildtest.sh` (stock kit; `EXTRA_CFLAGS=-I<public header dir>` where longan headers
are needed). Each keeps stock behaviour; `VENDOR BUG:` marks defects.
1. **sunxi_tvsystem_iommu_driver.c**: empty probe/remove; exists only so the DT nodes `tvcap@6800000`
   (IOMMU master 4) and `tvdisp@5000000` (master 3) get bound and attached to the IOMMU. 6/6 CRCs.
2. **sunxi-remap.c** (`/dev/sunxi_memremap`): ioctls MAP 0xc00c4400 / UNMAP 0xc00c6500 / FLUSH 0xc00c6700.
   MAP = `remap_pfn_range` of a caller-chosen physical range, no checks -> on stock (0777) any app has all
   of RAM. Confirms lock_nodes + hy450fix guard. Global unlocked state. 19/19 CRCs.
3. **ccu-sun50iw12-rtc.c** (Robin Hong, v1.1.0): 10 RTC clocks in sun8iw20 style; H713 boots the RTC 32 kHz
   from DCXO 24 MHz / 732 (LOSC_OUT_GATING bit 16 + LOSC_CTRL bit 1), matching mainline patch 0320's
   independent measurement; extra `dcxo24M-wakeup` gate (vendor feature BIT(29)); ext32k gate lacks the
   LOSC key (writes likely ignored [I]). Compiles with public longan headers (set_reg* are built-in only).
4. **gsensor_platform.c** (platform device `prj343x`): accelerometer hub. `/sys/devices/platform/prj343x/`
   `xyz_data`, `sensor_type`, `sensor_angle`, `sensor_offset` (write = calibrate, notifier 0x52),
   `sensor_report` (all 0777); uevents `SWAY=`/`ANGLE=`; cmdline `sensor_dir= sensor_swipe= sensor_pianzhou=
   cali_cnt= z_target= sensor_shake_diff=`. 19/19 CRCs.
5. **stk83xx** (STK8BA53): 7 files are the public Sensortek driver (tina-v821 BSP, same functions); the
   vendor additions are reconstructed in `stk83xx_hotack.c`: tilt angle (integer atan table, offset, filter)
   -> ANGLE=, movement -> SWAY=, SC7A20 support (reset on implausible samples), calibration.
   **/oem interaction (important for our `oem_ro` flag):** calibration writes `/oem/sensor_calib`; 8 s after
   probe the kernel opens `/oem/gsensor_data` O_RDWR|O_CREAT, retries every 8 s until it succeeds and then
   **keeps it open** -> this kernel-held file is the likely invisible holder behind the one-off `/oem`
   remount EBUSY after OTA v3 (a boot-time race). If the read-only remount wins, the failed open leaves an
   ERR_PTR in `stk_fp` that later code checks only for NULL -> running the vendor calibration, writing or
   **reading** the accel `angle_set` file would oops the kernel; the stored tilt offset is not loaded.
   Fix: bind-mount writable copies of both files from /data/vendor/hy450 before ~8 s uptime (roadmap item 1,
   extended to gsensor_data).
6. **virtual_power.c** (wangxiaoliang, X-Powers): fake supplies; HY450 instantiates only `virtual-ac`
   (always online, "charging", 50 %, 4000 mV, 4.0 C). Probe returns 0 even if registration fails. 11/11 CRCs.
7. **ntp8918.c** (NeoFidelity amp, compatible "rockchip,ntp-codec"): reset pulse + 9 register/coefficient
   blocks (~150 writes, speaker EQ/DRC). **Not bound on the HY450** (no DT node in base or dtbo); built for
   other Hotack boards. First power-on call mutes instead of initialising. 19/19 CRCs.
8. **mipsloader.c** (display MIPS loader, "Dual BSD/GPL"): U-Boot starts the MIPS; probe only takes over its
   clocks (400 MHz) and marks it RUNNING. `/dev/mipsloader` (0770 system:system, used by libmips.so/
   libtvpq.so): mmap limited to the reserved region; ioctl 0x10648 RESET/START (boot addr -> base+0x30,
   release soft reset)/POWER_DOWN (saves shared-memory window base+0x24/+0x28). suspend = power down,
   resume = reset. cmdline `panel_config=` -> /sys/class/mips/mipsloader_panelparam. 36/36 CRCs.
9. **motor-control.c** (focus stepper; agent-built, build re-checked here: 48/48 CRCs, BUILD_BUG_ON layouts).
   HY450 DT: 4-phase stepper PH4-PH7, one end-stop PH14 (active 1, both directions), half-step tables
   cw 01 09 08 0a 02 06 04 05 / ccw reversed, phase delay 1 ms, cycle 1; probe homes against the end-stop
   when it reads "at limit". `motor_ctrl` (0664) = `(cmd<<8)|[0x80 full_limit]|steps(1..18)` into a 20-entry
   queue run by a work item. cmd 1/2 and 8/9 share the end-stop path (difference: busy-wait vs sleep);
   3 flush, 4 set position, 6 low mark, 7 goto. End-stop bypass: `motor_ctrl_no_limit`, `motor_ctrl_time`.
   Vendor bugs: queue-full check never fires (20th command wipes the queue), cmd 7 makes the worker poll
   forever, possible endless back-off with the mutex held, unchecked delay/cycle values (long busy-waits),
   kstrtoul errors ignored, remove() frees GPIO 0. Writers (root/group only) can stall a CPU or drive past
   the end-stop.
10. **twi-sunxi.c** (I2C; agent-built, re-checked: 81/81 CRCs). Old "Pan Nan" engine + DMA "driver mode",
   not the 2021 rewrite in the public trees; every function rewritten from the decompile. HY450: only
   twi1 (0x2502400, 100 kHz) enabled, interrupt-per-byte engine (`twi_drv_used=0`, DMA never requested);
   the DT lists lsm6dsr, lsm6dsv, stk83xx and kxtj3 on it (probe picks the fitted chip). Latent bugs in
   the unused DMA mode (sends memory past the buffer, use-after-free on timeout); CPU-mode reads >= 32
   bytes return nothing but report success; FIFO timeout counter wraps.
11. **sunxi-owa.c** (S/PDIF; agent-built, re-checked: 59/59 CRCs). Public `sunxi-spdif.c` renamed;
   H713: clocks by index, 24.576 MHz from clk_pll 98.304 MHz, optional `pinctrl_used`. HY450: owa1
   (0x2037000) enabled with no pins muxed, used by the codec-less "sndowa1" card (likely internal/HDMI
   audio path [I]); owa0 disabled. Inherited bugs only (wrong RX status sysfs values).
12. **Alternate accelerometers** (agent-built, all compile, 0 CRC mismatches; lsm6dsr/lsm6dsv/icm4260x need
   stubs to link because they call unexported ST register code): kxtj3 (2 files), lsm6dsr, lsm6dsv,
   icm4260x. Hotack-written from Sensortek/Silan code; no public copy. icm4260x is a renamed lsm6dsv copy.
   **Measured on the device 2026-12-02 (`device-audit/sensor-bind.sh`, read-only):** bound drivers on i2c-1:
   stk83xx 1-0018 (the real chip, only input device), **kxtj3 1-000e and lsm6dsr 1-006b bound with no chip
   present**, lsm6dsv 1-006a unbound, no icm node. lsm6dsr created none of its 0666 attributes here.
   Consequences: kxtj3's failed probe frees its data but returns 0 -> **every system resume writes a byte into
   freed memory** (only matters if the projector ever suspends); kxtj3 also has its own copy of the tilt code
   and also opens `/oem/gsensor_data` (8 s after probe, retry 2 s) with no ERR_PTR/NULL check on store ->
   same oops risk as stk under oem_ro. `/oem/gsensor_data` exists (0 bytes, 0777, 1980 date);
   `/oem/sensor_calib` does not (never calibrated). lsm6dsr: unbinding would crash (destroy_workqueue(NULL)).
   Fix idea (hy450fix): unbind kxtj3 and lsm6dsr at boot -> NOT safe for lsm6dsr (crash); safer to leave them
   and avoid system suspend, or patch their pm ops. Open.

### Partly public files: vendor versions (public gk/d1 base + vendor changes applied, 2026-12-02)
- **sunxi-smc.c** (17/17 CRCs): ARM32 calls the monitor directly (readl 0x8000ff05, writel 0x8000ff06, efuse
  0x8000fe00/01). `/dev/sunxi_smc` (stock 0666) ioctl 0x5601 `{start_addr, count<=10, buf}` = read any physical
  address through the secure monitor, no checks (whether EL3 filters is unknown). No user write path. Node
  registered before its buffer exists (early ioctl -> NULL deref). lock_nodes (0660 media) stays needed.
- **sunxi-keyboard.c** (62/62 CRCs with gk headers): power key PL4 -> KEY_POWER, both edges, 10 ms timer +
  4x10 ms debounce; no short/long-press logic in the kernel (Android times it). Suspend: power GPIO is the only
  wake source. New sysfs `keyboard_verify` (**0777**, factory key test), `/sys/class/lradc/data` (0444).
  Bugs: >10 keys overflow `key_verify[10]`, `key_cnt`=13 overwrites the stack canary, busy-wait in a timer.
- **sunxi-ir-dev.c + rc-sunxi-keymaps.c** (64/64): all raw decoders enabled; IR wake: resume reads RTC reg
  0x07090100 (NEC frame stored by the standby firmware) and replays the wake key; DT `cir_param` holds 19
  address/power-key pairs. **No IR factory-wipe logic in the kernel** (0x3412 / HOME / VOL+ is user space).
  Keymap table identical to public (placeholder). Bugs: kfree of devm memory, wrong dev_id in free_irq.
- **irq-sunxi-nmi.c**: identical to public; no DT node uses it.
- **sunxi_thermal.c** (28/28): `get_temp = (reg + offset) * scale`; calibration `delta = (ft*100 -
  (reg+offset)*scale + ft_deviation) / scale`, `cdata = 0x800 - delta` into THS 0xa0. New
  `sun50i_tv303_ths_calibrate`: packed 12-bit efuse at SID+0x2c: ft_temp [11:0] (0.1 C), sensor0 [23:12],
  sensor1 [35:24]; `sun50iw12p1_ths`: 2 sensors, offset -2794, scale -67, ft_deviation 12000.
  **Measured on our HY450 (device-audit/sid-read.sh, read-only nvmem):** ft 0x138 = 31.2 C, s0 0x8cb, s1 0x8d5.
  **Mainline disagreement:** allwinner-h713-linux patch 0024 uses the H6 THS layout with the cell at SID+0x14,
  which reads 0x00000000 on our chip -> their thermal calibration would find no data on an HY450 [I: effect
  depends on their sun8i_thermal code, not checked]. Worth raising with that project.
- **sun50i-cpufreq-nvmem.c** (31/31): OPP column = `"0x%08x" % (chipid[15:0] | bin<<16)`, chipid = SID+0x00,
  bin = SID+0x30 bits [7:4]; the "speed" cell is read but unused. **Measured: chipid 0x0040, bin 0xa -> key
  0x000a0040** -> 1416 MHz @1.06 V / 1512 MHz @1.10 V, no 1296/1392 (matches scaling_available_frequencies).
  Unknown keys fall back to a default column (max 1392). Mainline patch 0055's note that the key comes from
  the speed cell (and its address 0xc074f808, another build) does not match this kernel.
- **sunxi_nsi.c** (54/54): memory-bus QoS; CPU-channel code removed, limit ioctls are no-ops. `/dev/nsi`
  0600 root; `/sys/class/nsi-pmu/hwmon0/port_{mode,prio,qos,select,abs_bwl,abs_bwlen}`, `pmu_timer` 0644
  (root can set bus priority/bandwidth limits). Inherited bugs: store handler overruns its stack buffer by
  one byte, out-of-bounds counters, possible divide by zero.
- **sunxi-ephy.c** (21/21): efuse-based PHY trim, new gmac_ephy_shutdown/powerup exports. Not used:
  `eth@4500000` disabled on the HY450.
- **sunxi_sram.c, sunxi-dump.c, platsmp.c**: identical to public; none active on the HY450 (no DT nodes;
  CPUs start via PSCI).
- **Clocks and pins** (agent-built; data verified field by field against the stock vmlinux with a gdb
  comparer, `50_clk_*`, results `out/clkcmp/*.rec.diff`; builds re-checked):
  - **ccu-sun50iw12.c** (18/18, 184 objects identical): base = older 2020 public file. Vendor: i2c->twi,
    spdif->owa; SDM tables on pll-video2 (critical), pll-adc (now ccu_nm), pll-audio (6 rates); register fixes
    (i2s2 0xa18, tvfe 0xd20 M width 5, dtmb M width 3, bus-lradc BIT(0)); new panel clock 0xdb4, 2400M/800M
    clocks used by mmc2; CPU PLL notifiers (gate BIT(27), bypass index 4); 139 clocks.
  - **ccu-sun50iw12-r.c** (11/11): public file with i2c->twi only.
  - **pinctrl-sun50iw12.c** (11/11, tables identical): 132 pins, 393 per-function differences to public
    (CI/TS on PD23-30 and PF0-28, io_disabled 0xf everywhere, IRQ mux 0xe); new noirq suspend/resume saving the
    whole PIO window. Bugs: PF21 has no gpio_out; resume rewrites write-1-to-clear IRQ status.
  - **pinctrl-sun50iw12-r.c** (6/6): 21 pins (PL12-15 hdmi1/2, new bank PM0-4), two IRQ banks {L, M}.
  - **Vendor vs mainline (leads, NOT verified against the whole patch series):** the agent compared against
    early patches. Checked one: the IRQ mux 0x6-vs-0xe point is already fixed in mainline 0140. Still to check
    in the current series: pll-periph0/1 post-divider (4 vs vendor 2), cpux/ahb/apb/mbus parents and widths,
    owa0-tx/owa1-rx register swap (0xa34/0xa40), hdmi-audio/cap-300M gate bits (BIT(0)/(1) vs BIT(31)/(30)),
    RST_BUS_NAND = vendor's DRAM bus reset (0x80c BIT(16)), PL pin names (s_rsb vs vendor), CPU notifier gate.
    Mainline boards run, so a difference can also be a deliberate, measured choice.
  - Vendor headers not reconstructed (vendor CLK_NUMBER, pinctrl desc without banks/bank_base).
- **sun50iw12-codec.c** (+ vendor header; 56/56): speaker path = codec lineout + GPIO PA. Two on/off controls
  "Speaker"/"Headphone" (no DAPM output widgets); Speaker=On: lineout on, 160 ms, PA GPIO = pa_level. Kernel
  has **no DRC/EQ/HPF** (DT flags parsed, unused) -> EQ/volume shaping is done by the HAL in the MSP audio DSP, set from audio_config.ini (corrected 2026-12-07, see audio.md).
  "Speaker Volume" = DAC_REG[4:0], 2..31 = -43.5..0 dB in 1.5 dB steps. **Measured 2026-12-02 (read-only
  audiocodec_reg):** DAC_REG 0x0b15fc7a -> 26 = -7.5 dB (DT speaker_vol); DAC_VOL_CTRL 0x1a0a0 -> 160/160 =
  0 dB digital, DAC_VOL_SEL on. So up to +7.5 dB analog headroom exists (untested for distortion/speaker
  safety). Vendor bugs: PA stays off after resume until the HAL re-sends Speaker=On; probe/suspend set the PA
  GPIO to "15" (on) for an instant before off (likely pop); adc_route_enable ignores its argument; ADC
  channel mask 1-bit for a 2-bit field. sysfs `audiocodec/{audiocodec_reg,interi2s_reg,loopback}` 0644:
  root can write raw codec registers, everyone can read the dump. No tinymix on the image.
- **sunxi-hci.c** (57/57): one-time USB PHY resistor calibration per port (RESCAL 0x03000160), TX
  pre-emphasis 2, close_clock now asserts the PHY reset (public bug fixed). `/sys/class/hci_reg/*` 0644.
- **sunxi-simple-card.c** (39/39): identical to public except HDMI format 10 named "DDP". HDMI audio format
  control values (cards "sndhdmi*"): 0 NULL, 1 PCM, 2 AC3, 3 MPEG1, 4 MP3, 5 MPEG2, 6 AAC, 7 DTS, 8 ATRAC,
  9 ONE_BIT_AUDIO, 10 DDP, 11 DTS_HD, 12 MAT, 13 WMAPRO.

## Caveats
- Vendor edits inside stock kernel files (not sunxi-named) are not covered yet: a fair diff needs the Android
  common kernel android11-5.4 at the matching tag, not vanilla 5.4.99 (`17_stockedits.py` vs vanilla is noisy).
  Lead: `success_walk_trace` in fs/namei.c.
- Decompiled code is a reference to rewrite from, not compilable source.
