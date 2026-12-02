# Firmware deep dive (offline RE, 2026-12-01, July build 20250731)

This page covers four offline studies of the verified July firmware files. None of them touched the device. Each full report has evidence: addresses, strings and disassembly.

- Bootloader: `re/bootloader/REPORT.md` (+ `envtool.py`)
- Kernel and drivers: `re/kernel/REPORT.md`
- Vendor services and init: `re/vendor/REPORT.md`
- Display coprocessor, panel, keystone, secure storage: `re/display/REPORT.md`

[C] means confirmed in code or bytes. [I] means inferred.

## Bootloader chain
- **Boot order:** boot0 (eGON, no TOC0) → sunxi-package at 0x1004000, with a backup at 0xC00000. The package holds U-Boot 0x4a000000, ATF BL31, SCP/AR100 firmware, OP-TEE and the DTB. [C]
- **Secure boot is OFF.** toc0/toc1 are placeholders and U-Boot reads SID secure bit = 0. [C]
  - **AVB is not enforced.** U-Boot only checks that vbmeta exists, then reports `device_state=locked`. "Locked" is cosmetic.
  - Modified boot, vendor_boot or even a modified U-Boot will boot. They only need the stamped sum32 checksums, which burnboot recomputes.
- **The env CRC is solved.** It is zlib CRC32, little-endian at [0:4], over [4:0x20000]. `re/bootloader/envtool.py` reproduces env.fex and env_a byte-exact.
- **A/B try counters are used.** `android_ab_select` decrements tries and marks a slot unbootable at 0, then falls back. [C] This corrects visorcraft's "no try counters".
- **Recovery entry points:**
  - `reboot bootloader`: sunxi fastboot. Flashing is allowed while secure = 0, even though the device reports "locked".
  - `reboot efex`: USB burn mode for PhoenixSuit.
  - `reboot uboot`: stops at the U-Boot prompt, which looks like a hang without a UART.
  - Misc commands work the same way. There are no key combos in the DT. **Correction (re/bootloader/REPORT.md corrections 1-2): U-Boot itself acts on HOME/VOL+ x3 at power-on (factory reset, wipes /data) and on a USB-stick update at power-on.**
- **UART0 = PH0 (TX) / PH1 (RX), 115200.** To abort autoboot with bootdelay=0, hold `s` at power-on (three are needed). On boot0, `2` enters FEL. The physical pads are not located yet.
- **burnboot** (the OTA custom step) writes:
  - boot0 → 0x20000 then 0x2000
  - package → 0xC00000 then 0x1004000
  - then zeroes 1 MiB at 0x12A6000

  It recomputes both checksums and **does not keep the device's DRAM-scan values** in boot0 (fine in practice: v1c booted).
- **Feb vs July U-Boot:** July loads the TSE picture data from /oem first, has a rebuilt SCP (v1.3-3), and adds an lsm6dsv accelerometer node.

## Kernel and drivers
- **Physical-RAM devices (/dev/mem equivalents):** `/dev/hidtvreg`, `/dev/sunxi_memremap`, `/dev/cpu_comm`, `/dev/demux`. All are 0777.
  - SELinux grants them to priv_app, the audio HAL (the :14035 console process), tvserver and the graphics HALs.
- **bl_duty:** a NULL dereference (bl_nums = 0), turned into a reboot by `panic_on_oops=1`. **Reading or writing it crashes.**
  - blid/fanid show *counts*, not the selected index. They also accept any index, which leads to an out-of-bounds kernel write via speedlevel (root only).
- **Fan watchdog:** powers the device off when the fan should run but its tach reads too slow (about 8 s). This is the only thermal protection, because there is no NTC. **Corrected 2026-12-02:** `fan2power=0` (lamp + fan off, used by the screen-off screensaver) sets a flag that pauses this watchdog, so it does not power off.
- **Focus motor:** `motor_ctrl_no_limit` and `motor_ctrl_time` bypass the end-stop (commands 8/9 do not; corrected 2026-12-02, vendor-driver-source.md).
- **Thermal:** the 80 °C trip has nothing bound to it. **CPU and GPU throttling only starts at 105 °C** (critical 115 °C). Trips are writable at runtime (`THERMAL_WRITABLE_TRIPS`).
  - OPPs: corrected by measurement 2026-12-02 (hardware.md): 1200 MHz at 0.96 V ... 1512 MHz at 1.10 V; 1392 MHz is not offered.
  - GPU DVFS is off.
- **GPU:** Mali-G31, `mali_kbase.ko` **r20p0-01rel0** (UK 11.17, circa 2019), `/dev/mali0` 0666.
  - Unpatched against bugs exploited in the wild: CVE-2021-28663, CVE-2021-28664, CVE-2022-38181, CVE-2023-4211 (version ranges per ARM advisories) [I-high].
  - Any installed app can reach it.
- **Kernel config:** SELinux: **measured permissive** (the `androidboot.selinux=permissive` cmdline from vendor_boot wins; the earlier "enforced by user-build init" inference was wrong).
  - MODULE_SIG off, MODVERSIONS on, 10,290 symbol CRCs available. **Our own .ko modules are feasible.**
  - ftrace is exported, so hot-patching is possible.
  - Build without stack protector, or with the per-task SSP plugin.
- **Input, sensor and misc drivers (2026-12-01, scripts and raw output in `re/drivers-misc/`):**
  - Of the extra vendor modules only `xvatouch.ko` is loaded (init.camera.rc). It creates the 0-event virtual touchscreen "HYSD-VATOUCH368" (MT 3000×3000, HOME/BACK). The tpjz_allwinner app's `libXcTouch.so` (camera-based projected touch) injects into it through evdev. SELinux gives no app domain `input_device`, so the feature is dead on enforcing builds [I].
  - gslX680new, init-input, stk3x1x (proximity/ALS), hall_sensor, gspca_main (no subdrivers; UVC is built in), logger and incrementalfs are **not loaded**, and the DT has no ctp/lightsensor/hall nodes. They are dead weight [C].
  - `/dev/input/*` is **0666** (vendor ueventd). SELinux limits it to system_server, inputflinger, multi_ir and a few others [C].
  - `/dev/sunxi_smc` 0666: ioctl 0x5601 reads up to 10 words from any address via the secure-monitor readl SMC (0x8000ff05) [C]. `/sys/class/lradc/keyboard_verify` is 0777. `/sys/class/sunxi_info/sys_info` (serial, chip type) is 0644, and `key_info` reads named efuse keys as root.
  - The crypto engine driver (`CRYPTO_DEV_SUNXI`) is **not built**. AES/SHA2 use the ARMv8 CE instructions, and hwrng is the OP-TEE RNG [C]. There is no DRAM devfreq (`ARM_SUNXI_DMC_DEVFREQ` off) [C].
  - **IR:** the s_cir raw receiver (sunxi-ir-dev.c) feeds rc-core NEC/RC5/RC6 → input `s_cir_rx`. `multi_ir` maps it by NEC address via `customer_ir_<addr>.kl` (in /vendor/usr/keylayout and /oem/keylayout) onto uinput `sunxi-ir-uinput`. Wake codes come from DT `cir_param`/`standby_param` (19 address/power pairs, incl. fd02:0x1d and ff00:0x14).
  - `customer_ir_3412.kl` maps a factory remote: PRJ_FACTORY_RESET, PRJ_CLR_DATA and test modes. Any NEC address-0x3412 transmitter can send them [C mapping, I effect].

## Vendor services and init
- **tvserver (root, 176 methods):**
  - PQ: `setPQValue` types 1–21, picture modes, gamma, white balance.
  - HDMI/EDID/CEC.
  - Sensitive calls: setEnv, DRM key setters, import/export to any path as root.
  - **SELinux allows untrusted apps to call it.**
  - There is no keystone, fan or lamp control in it.
- **Keystone** = SurfaceFlinger `transact(1050)`, token `android.ui.ISurfaceComposer`, 8 floats 0..1 in the order LB, LT, RT, RB.
  - It is a GLES 4-corner bilinear warp in `libkeystone.so`. There is **no 8-point mode**.
  - IDisplayConfig has 34 methods and **no keystone ("transaction 36" doesn't exist)**.
  - The manual limit is `manualKeystoneWidth/Height` = 1000 in `/oem/shortcuts.config`.
- **Root triggers reachable by apps:**
  - The unprotected broadcast `com.htc.hotel_server_run` makes PhoneWindowManager set `persist.sys.hotelserver_run=1`.
  - That runs root `hotel_server.sh`, which copies files from `/sdcard` into `/oem`: customer.prop (loaded by init), preinstall APKs (silently installed), and the bootlogo into bootloader_a.
  - `persist.sys.replace_start` copies from USB into `/oem`.
  - `/oem/etc/grant_permission_apps.ini` etc. grant permissions silently.
  - `persist.vendor.dbgserver=1` starts a root TCP debug server.
- **More root paths:** `systemmixservice` (root binder `softwinner.systemmix`: getFileData/putFileData on any file, setproperty, mount).
- **Unprotected broadcast `com.htc.set_fan_power`** lets any app cut the fan [I]. Correction 2026-12-02 (vendor-driver-source.md): `fan2power=0` also pauses the stall watchdog, so the device does **not** power off; the fan just stops while the LED keeps heating.
- **Sound trigger stub (:14035):** the audio HAL doesn't link it, but the VINTF manifest declares it. Remove both or keep the firewall.
- **Usable features:**
  - lip-sync `spk_delay`/`owa_delay`, 7-band EQ, `avc_*` (AudioManager.setParameters)
  - picture modes and PQ via tvserver
  - HDMI hotplug callback (for auto-switch)
  - CEC
  - projection mode broadcast

## GPU driver options (researched 2026-12-01)
This research corrects an earlier claim that "a newer kbase is impossible".

**Stock driver [C]**
- `libGLES_mali.so` and `mali_kbase.ko` are both r20p0-01rel0, UK 11.17.
- The kernel module is insmodded from `/vendor/lib/modules` in `on post-fs` (init.sun50iw12p1.rc:45). That is before Magisk's post-fs-data, so replacing the file through Magisk comes too late. We would need an rmmod + insmod before SurfaceFlinger starts [I].
- The module is not stripped (1878 symbols). The sunxi glue (`sunxi_chang_freq_safe`, the clk/regulator/reset/SID-bin code) can be rebuilt from it.

**ABI compatibility [S, kbase source]**
- The handshake keeps major 11 and negotiates down to the client's minor.
- A newer kbase up to **r38p1/r38p2** still accepts the r20p0 blob. (Corrected 2026-12-02: r38p1 is UK 11.35, but
  r38p2 reports **UK 11.38**, measured on the device and in the Amlogic/LineageOS r38p2 header; minors are not
  monotonic across branches: r42p0 = 11.37, r43p0 = 11.38, r44p0 = 11.39, r47p0 = 11.42.)
- From r42p0 onwards, the legacy `MEM_JIT_INIT_11_5` ioctl and the JIT info copy are removed, so the old blob's JIT breaks. Using r47p0 would need a ~100-line compat patch.

**Blob-side ABI, from disassembly (2026-12-01) [C unless marked]**
- Scripts and raw output are in `re/mali/`.
- All 37 ioctl call sites are in `libGLES_mali.so` 0x35e000–0x361000: 36 `blx ioctl@plt` plus one tail call through a veneer (GET_DDK_VERSION).
- kbase ioctls used (nr): 0 VERSION_CHECK, 1 SET_FLAGS (flags & 0x7a), 2 JOB_SUBMIT (stride 48 = pre-renderpass `base_jd_atom_v2`), 3 GET_GPUPROPS (parser is table-driven and skips unknown keys), 4, 5, 6, 7, 8, 9 (legacy HWCNT_ENABLE), 12, 13, 14 **JIT_INIT 16-byte `_11_5` (0x4010800e)**, 15, 17, 18, 19, 20–25, 27, 38.
- Also uses the hwcnt-reader fd ioctls (magic 0xBE), and mmaps the tracking page (`mmap64(0, 0x1000, PROT_NONE, MAP_SHARED, fd, 0x3000)`).
- Handshake sends 11.17 (`0x0011000b` at 0x35ee4e). It needs major == 11 exactly and accepts any kernel minor >= 17 (0x3603e4).
- Soft jobs JIT_ALLOC (0x209) and JIT_FREE (0x20a) are built at 0x321d64. The r20 kernel copies JIT info in 40-byte items.
- The blob reads Arm gralloc's `private_handle_t` directly: version 12, numFds 2, numInts 53, magic 0x3141592 at +20 (0x2858c0). It is coupled to `gralloc.ares.so`, which dlopens the blob.
- It reads no Android properties: there is no property API import. It does read `MALI_*` env vars (cdbg). The LLVM-based shader compiler is embedded.

**Exploited CVEs affecting r20p0 [S, MITRE/CISA KEV]**
- 2021-28663/28664/29256
- 2022-22706, 2022-38181
- 2023-26083, 2023-4211
- Not in KEV, but affecting r20p0: 2022-36449, 2022-46395, 2023-6241.
- r38p2 still lacks the fixes for 2022-38181 (fixed in r40), 2022-46395 (r42) and 2023-26083/4211 (r43). These would have to be backported.

**Sources**
- The Google Nest mali-driver mirror has r20p0 through r47p0 Bifrost kernel trees.
- No public Allwinner GPU glue exists.

**Panfrost**
- Works on mainline H713 (6.18, Debian projects).
- On Android it would mean a whole new kernel plus Mesa/drm_hwcomposer, and it would break the vendor HWC and keystone. Not practical.

**Performance**
- A newer kbase gives marginal gains with the old blob [I].
- The real lever is the GPU clock. The DT has OPPs from 150 to 700 MHz but `dvfs_status=0`, so it runs at a fixed clock. The actual clock still needs to be measured on the device.
- Tunables already in r20p0: `power_policy`, `core_mask`, `js_*`.

## Video decoding (checked 2026-12-01) [C]
Decoding runs on separate fixed-function hardware, not on the Mali GPU. There are two blocks:
- **Allwinner VE ("Cedar")**: kernel `sunxi-ve.ko`, a thin "user mode CEDAR device interface" in vendor_boot. Codecs: H.264, H.265 (max 4096×2160), MPEG-1/2/4, VC-1, WMV, DivX/Xvid, VP6/VP8, MJPEG and AVS.
- **Google VP9/AV1 block**: kernel `google-ve.ko` ("User mode GOOGLE VP9/AV1 device interface"). Userspace `libawvp9Hw*.so` and `libawav1.so`.

The decode logic is in silicon and nothing loads firmware into it. All the "smarts" sit in the closed userspace libraries:
- `libvdecoder.so` (CedarC "stable_v1.4.0")
- the OMX plugins `libOmxVdec.so` / `libOmxCore.so`
- `media_codecs.xml`: OMX.allwinner.*, including `.secure` variants that go unused because there is no Widevine TA

Two things can't change: the codec list and the maximum resolution are fixed by the hardware.

## Display coprocessor, panel, secure storage
- **MIPS display coprocessor:** display.bin = MIPS32 FreeRTOS Trident/V-Silicon "TV303" picture engine (HDMI-RX, HDCP, scalers, NR, PQ, panel timing). Loaded by U-Boot `do_boot_mips` and `/dev/mipsloader`.
  - It has **no keystone code**.
- **Panel:** ProjectID **0x0030**. panel_config: 1920×1080 dual LVDS, 143 MHz, 60 Hz.
- **pq_colortemp.ini is flat** (all gains 512), so Standard, Warm and Cool are the same.
  - Picture-mode overrides are searched in `/data/vendor/tvconfig/` first, which is reversible.
- **July database.TSE is older than Feb's** (2024-09-12 vs 2024-10-25). They differ in the BlackExtension/COLDEP area.
- **Secure storage = raw eMMC 0x600000** (not `private`, which is empty), unencrypted.
  - Present: HDCP 1.4 and 2.2 keys, the serial, a factory JSON.
  - **No Widevine keybox, no attestation keys.**
  - Only Gatekeeper and Keymaster TAs exist, so **L1 is impossible**.
- **Must preserve:** eMMC 0x600000–0x60E000, Reserve0_a, media_data (`/oem`). All are in `backup/`. A PhoenixSuit full flash may wipe the keys.

## Firmware-level v3 options (ranked by value / risk)
| # | Change | Value | Risk | How |
|---|---|---|---|---|
| 1 | Close the app-reachable root paths: reset hotel/replace/dbgserver props, no-op `hotel_server.sh`/`replace_file.sh`, block the `set_fan_power` and `hotel_server_run` broadcasts, neutralise systemmixservice, lock the 4 physical-RAM devices | High | Low | Module v1.3 (+ Guard) |
| 2 | Thermal: trip 105 → ~90 °C and/or CPU cap 1.2–1.4 GHz | High (heat, noise) | Low | Module service.sh |
| 3 | Lip-sync delay, EQ, picture modes/white balance, 4-point keystone UI, HDMI auto-switch | High (features) | Low–med | Guard app |
| 4 | Sound-trigger stub removed (library + manifest entry) | Med | Low–med | Module |
| 5 | Env edits (bootdelay 3, bootargs) via our OTA's env.fex | Med | Low | OTA custom.zip + envtool |
| 6 | Hot-fix kernel module (prj bounds checks, bl_duty guard, mmap restrictions) | Med | Med | Own .ko |
| 7 | vendor_boot cmdline: drop `selinux=permissive`, add `init_on_free=1` | Med | Low–med | OTA |
| 8 | Patched Mali r20p0 driver (backport the 4 exploited fixes) | High (security) | Med–high, large effort | Own `mali_kbase.ko` |
| 9 | Locate UART pads for a hardware rescue path | High (safety) | None | Hardware |
| 10 | Patched U-Boot | Low | High (single copy) | Avoid |

## Never
- Secure-boot fuse/SID writes, toc0/sboot images, `burn_secure_mode`.
- pst erase, secure-storage writes, tvserver `setEnv`, the key setters and `factorySet{DDR,Panel}`.
- Hand-edits to the boot0 DRAM params, burns without FEL/UART ready, writes to 0x12A6000.
- The bl_duty, CameraGpio and gpios nodes, raw writes to fan2power outside the vendor screen-off path (it is safe, but leave it to the framework), the motor no-limit commands, writes to `/dev/mipsloader`, patches to display.bin or TSE files, and the timing fields in panel_config.

## Round 2: all drivers, apps and the secure world (2026-12-01)
Every report lives in `re/<area>/REPORT.md` or in a wiki section. The areas are `mali`, `mali-kernel` (plus `ROUTES.md`), `drivers-tv`, `drivers-misc`, `emmc`, `febjuly`, `secure` and `malware`. Wi-Fi is on `wireless.md`. Vendor apps are in `reverse-engineering.md`. Framework and casting are in `security.md`. Community knowledge is on `community-4pda.md`.

### Most important new findings
- **Casting (toofifi, system uid).**
  - It takes remote control from anyone on the LAN with **no authentication** on TCP 7889 / UDP 6889. A sender can inject keys, touches and text, and launch any app.
  - Its self-updater installs APKs over plain HTTP from server.mphotool.com:8680. The only check is an MD5 the server supplies.
- **adbd has a vendor root switch.** `hotack.adb.root=1` makes adbd run as root. `service.adb.tcp.port=5555` is set.
- **Permission-grant whitelist.** `PrjScreen.isPackageAllowGrantPemission` gives every permission to a fixed list of package names. `/oem/etc` can override that list.
- **Security patch level.** It is genuinely 2022-02-05; fixes from May 2022 onwards are missing. All APEX modules are still the factory versions.
- **More physical-RAM holes.** The Cedar VE nodes `/dev/cedar_dev` and `/dev/cedar_go` are 0666. Their mmap length is unchecked, and priv_app, mediacodec and system_app can reach them. `/dev/sunxi_smc` is 0666 and allows a secure readl.
- **Mali r20p0 has none of the CVE fixes** (checked in code). The GPU runs at a fixed maximum OPP (600 or 700 MHz depending on bin) with no GPU thermal throttling.
- **Factory IR remote.** `customer_ir_3412.kl` maps PRJ_FACTORY_RESET and PRJ_CLR_DATA, so any IR blaster can send them.
- **Power key.** A short press does nothing at the moment, because closedialog is disabled.
- **Vendor manual keystone.** Resolved offline 2026-12-02: SurfaceFlinger writes persist.display.keystone_* itself on 1050 and reads them at boot [C, scripts in re/guard2/]. Confirm once on device.
- **No auto-focus hardware.** There is no camera, and the vafocus calibration keys are absent.
- **Secure world.**
  - BL31 is a debug build of ATF v1.0.
  - The efuse-burn SMC and `sid_efuse` ioctl 0x5602 exist, but only root or the kernel can reach them.
  - The OP-TEE TA key is the vendor's own, not the default key, so there is no TA-loading hole.
  - "Off" is a fake power-off: the AR100 keeps watching for IR, CEC and the power key.
- **dtbo.** U-Boot applies overlays without checking them. That makes thermal, GPU-dvfs and IRQ fixes possible through our OTA. Today's overlays are demo templates.
- **Feb → July.** July ships an older PQ database and a camprjspe.ini for other optics. CloseDialog gained a mic, internet access and a DeepSeek key, but it is disabled on our unit. The `replace_file.sh` copy got wider.
- **Malware (StoreOS v46).**
  - Silent install, uninstall and launch as the system user, with no second stage.
  - ExpandSDK is adware. EventUploadService is telemetry.
  - The hosts list is missing event-api.aodintech.com and euads-o.api.leiniao.com, and the IP 139.199.190.220 is not blocked.

### Plan: module v1.3 (systemless, reversible)
1. **Root and permission paths.**
   - Reset `hotack.adb.root`, `persist.sys.{hotelserver_run,replace_start,license_file,cp_oem_config,install_start}` and `persist.vendor.dbgserver`.
   - Replace `hotel_server.sh` and `replace_file.sh` with no-ops.
   - Replace the 4 whitelist `.ini` files with empty versions.
   - Pin `fan2power`.
   - Remove `customer_ir_3412.kl`.
2. **Device nodes.** Chmod and chown: hidtvreg, sunxi_memremap, cpu_comm, demux, mcu_comm, cedar_dev and cedar_go (media), dtmbip, sunxi_smc, i2c-2, video*, input*, bootevent, the 0777/0666 prj and motor nodes, and the wifi rf nodes. Verify picture, PQ, CEC, video and casting after each group.
3. **Network.**
   - Firewall the toofifi control ports (7889, 7890, 8890, 10008–10013, UDP 6777–6999, 10014–10016), plus 14035 and 5555.
   - Hosts: add event-api.aodintech, euads-o.api.leiniao, leiniao.com, server(2).mphotool.com and develop.waxrain.com.
   - Firewall 139.199.190.220.
   - Disable the toofifi UpgradeService.
4. **Thermal.** CPU trip 105 → 90 °C and/or a cap of 1.2–1.4 GHz.

### Plan: Guard 2.0
- Power menu (via `persist.sys.power_package`/`power_class`) and a sleep timer.
- A 4-corner keystone that persists.
- Better auto keystone from xyz_data.
- Lip-sync using the ALSA DelayLine (0–500 ms) or `spk_delay`.
- Picture modes and PQ.
- Lamp level.
- HDMI auto-switch (`TIF_HOTPLUG_CHANGE`) and a boot source.
- Watchers for the malware indicators and for property changes.

### Later
- Patched kbase: r38p2 + 4 fixes.
- dtbo fixes.
- Back-port the Feb PQ database and camprjspe.ini after an A/B test.
- Empty the whitelist through services.jar.
