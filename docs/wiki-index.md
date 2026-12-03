# HY450 projector wiki

This is the working knowledge base for modding the Magcubic HY450. Read this page first, then open the page you need. Keep it current. Every finding, decision, dead end or verified result goes into the right page **and** gets one dated line in [log.md](log.md).

## Pages
| Page | What it holds |
|---|---|
| [device.md](device.md) | Hardware/software identity, partitions, how to connect (ADB) |
| [security.md](security.md) | Malware, backdoors, keys, network endpoints, what's been neutralised |
| [backup.md](backup.md) | The verified eMMC backup: where, what, how to restore |
| [ota-20250523.md](ota-20250523.md) | The vendor update 20250227→20250523: what it changes (summary + link to full report) |
| [root.md](root.md) | Root plan, research on comparable units, risks, prerequisites |
| [custom-firmware.md](custom-firmware.md) | Plan/discussion for our own firmware and security patching |
| [kernel.md](kernel.md) | Extracted kernel, embedded config/headers, what kernel patching is feasible |
| [mods.md](mods.md) | Mods we built and installed (Guard app, WebView overlay): what they do, status, undo |
| [vendor-firmware.md](vendor-firmware.md) | Vendor/third-party firmware images we have (androidpctv July 2025 full image): identity, authenticity, uses |
| [v3-plan.md](v3-plan.md) | v3 proposal: research findings, candidate items, what to avoid |
| [reverse-engineering.md](reverse-engineering.md) | RE findings: fan control (fixed speed), accelerometer IRQ-storm fix, port→process map, sound-trigger console, Widevine L3, keystone props |
| [firmware-deep-dive.md](firmware-deep-dive.md) | Offline RE of bootloader (secure boot off, AVB not enforced, env CRC, fastboot/efex/UART), kernel (physical-RAM devices, 105 °C throttle, Mali r20p0 CVEs), vendor services (tvserver, root triggers), display MCU/keystone/secure storage, ranked v3 options. Full reports in `re/*/REPORT.md` |
| [wireless.md](wireless.md) | Wi-Fi/BT: AIC8800 detection and loading, driver/firmware versions, private ioctls, world-writable nodes, power knobs, MAC derivation |
| [community-4pda.md](community-4pda.md) | 4PDA HY450 thread digest (Feb 2025–Nov 2026): posted firmwares/tools, LED-trimmer fix for LCD burn-in, cooling mods, spare parts, variants (450C/Max), user problems mapped to our findings |
| [hardware.md](hardware.md) | Thermals, fan driver findings, cooling mod research |
| [tools.md](tools.md) | Tools and scripts we built or installed, and how to use them |
| [log.md](log.md) | Dated, append-only progress log |

## Current status (update this block)
- **Android 17 (night of 2026-12-02, offline):** the unmodified raspberry-vanilla TV baseline **built successfully** (4 h 27 min). Our product `aosp_hy450_tv` (device/magcubic/hy450: 64-bit only, low-RAM ATV, Panfrost via a regenerated Mesa, USB-stick layout so the eMMC is untouched) and a 6.18 kernel with the Android config fragment are built/written. **First `aosp_hy450_tv` build succeeded 2026-12-02 23:53** (boot/system/vendor images, Panfrost, Wi-Fi/BT modules + firmware, our BT attach tool), and the USB-stick image file `~/build/h713/hy450-usb.img` is made by `re/newos/163`. Next: first hardware boot over FEL + USB stick (needs the USB A-to-A cable; writing the stick is a user step). **Closed Mali variant `aosp_hy450_tv_mali` built 2026-12-03** (kbase g29p1 + Rockchip g15p0 blob + Arm gralloc r54p3 + our mapper 4 adapter; all blob symbols resolve; image `~/build/h713/hy450-usb-mali.img`), to test after the Panfrost boot. Details: own-os.md last section. Details: own-os.md last section, sources in `mods/android-hy450/`.
- **SELinux plan 2026-12-02 (offline, not installed):** draft rules + staged runtime-enforcing plan in `re/selinux/`, summary in security.md. Next: Stage 0 capture on the device (exercise all features, collect denials, getprops, `magisk --preinit-device`).
- **Measured 2026-12-02:** SELinux is PERMISSIVE (any app can open the 0777 memory devices; lock_nodes is the priority). Wi-Fi AIC8800D80, CPU 1512 MHz at 1.10 V, GPU stock 700 MHz, screen-off screensaver on (hardware.md).
- **Roadmap after v3:** [roadmap.md](roadmap.md) (ranked research 2026-12-02).
- **Own OS (research):** [own-os.md](own-os.md); **vendor driver source:** [vendor-driver-source.md](vendor-driver-source.md) (2026-12-02).
- **Public repo:** https://github.com/Celegans12/hy450-unchained (local clone projector/hy450-open; regenerate with re/newos/143 + leak scan 144 before every push).
- **Own OS build state 2026-12-02 (offline, nothing on hardware):** Linux 6.18.38 H713 kernel + HY450 DTB + U-Boot built; Mesa 26.3.1 Panfrost for Android 17 built; closed-driver route chosen as an option: 64-bit Rockchip g15p0 Mali blob (UK 11.36) + **Arm kbase g29p1 (newest public, UK 11.46) compiling for 6.18** (`mods/kernel/mali/out-g29p1-mainline`; r47p0 build kept as fallback). Next: Arm open gralloc4, then first hardware test.
- **State 2026-12-02:** module **v1.3** + **Guard 2.0**, flags `lock_nodes`, `oem_ro`, `hy450fix` (cedar limit enforced) and **`mali_r38` (patched GPU driver r38p2 at boot)**. **OTA v3 installed (slot B, init_on_free=1).** All v3 items done. See v3-plan.md.
- **State of the device (2026-11-30 evening):** **July 2025 `Projector.20250731.195040` on slot a, rooted with Magisk v31.1**, U-Boot 00024. **HY450 Hardening module v1.2 active (+ accel IRQ fix, 14035 firewall, prj perms)**: wifi su + qw neutralised, mmcblk0 660, hosts blocklist, the 5 vendor apps hidden, StoreOS fully uninstalled, **otacerts = our own key**. Plus Guard 1.1 and WebView 158. Launcher: MagcubicOS.
- **Next (2026-12-01):** all offline v3 work is built, none of it installed (v3-plan.md "Firmware v3: hard steps"): hy450fix.ko, module v1.3 (+ opt-in flags), Mali r38p2 driver, OTA v3, Guard 2.0. Device test order when the projector is back: v3-plan.md "Device test order".
- **Direction (decided 2026-11-30):** hardened Android. Next: no-flash fixes (system-signed helper + WebView overlay), then the cable, then clean-stock firmware.
- **2026-12-01 deep dive done** (firmware-deep-dive.md): secure boot off and AVB not enforced (fastboot/efex usable); new risks found: 4 world-open physical-RAM devices, app-reachable root copy trigger (`com.htc.hotel_server_run`), unprotected fan-off broadcast, systemmixservice any-file root, Mali r20p0 with in-the-wild CVEs, throttling only at 105 °C. Not yet fixed; planned for module v1.3 / v3.

## Conventions
- **Status labels:** *[C]* = confirmed by measurement or code. *[I]* = inferred. *[S]* = from an external source (with a link and date).
- **When a page disagrees with a fresh measurement, trust the measurement and fix the page.**
- Raw data lives outside the wiki (`device-audit/`, `backup/`, `ota/`). The wiki links to it rather than copying it.
