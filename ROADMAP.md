# Roadmap

Rough order. Dates are when things happened, not promises.

## Done
- [x] Full audit of the stock firmware: apps, framework, init, kernel, bootloader, drivers (2026-11/12)
- [x] Malware, adware, telemetry and both updaters disabled; `com.hotack.*` auto-disabled
- [x] Root backdoors stubbed (`wifi`, `qw`, `systemmixservice`, `hotel_server`, `dbgserver`)
- [x] Physical-memory nodes and the eMMC node locked; `/oem` read-only (audio HAL fixed to cope)
- [x] Own OTA signing key; OTA v3 installed (init_on_free on)
- [x] hy450fix.ko: first self-built kernel module running on the stock kernel
- [x] Mali kernel driver r38p2 with CVE backports running under the stock GPU userspace
- [x] Vendor built-in drivers reverse-engineered back to compilable C
- [x] HY450 board profile for mainline Linux 6.18 (device tree, U-Boot, 2 GB DRAM)
- [x] Mesa 26.3.1 Panfrost built for Android 17
- [x] Arm Mali kbase r47p0 and g29p1 ported to Linux 6.18
- [x] Survey of every public 64-bit Mali-G31 Android driver; Rockchip g15p0 chosen

## In progress
- [x] Android 17 (raspberry-vanilla TV template) baseline build on our machine
- [x] HY450 device tree for Android: kernel 6.18 + Android config, Panfrost first, minigbm, drm_hwcomposer, AIC8800 Wi-Fi
- [x] USB-stick image script (GPT by name, extlinux boot partition for our U-Boot)
- [x] First full `aosp_hy450_tv` build (2026-12-02)
- [x] First boot on the projector (FEL + USB stick, 2026-12-05/06): Android 17 boots to the launcher
- [x] gralloc with mapper 5 + in-process mapper 4 adapter for the closed driver (Arm r54p3 gralloc, 2026-12-03)
- [x] Closed-driver Android 17 product `aosp_hy450_tv_mali` builds (2026-12-03)
- [x] Closed-driver (Mali) image boots and runs: Wi-Fi, BT, remote, sound, Google login, YouTube + Widevine L3, HDMI-in (2026-12-06/07)
- [x] Hardware video decode via V4L2 request (cedrus: H.264/HEVC/VP8/VP9; AV1 core via hantro, fixed 2026-12-07)
- [x] Freeze at stock CPU clocks traced to the vdd-cpu ramp delay (stock 25 µV/µs vs 2500); stable at 1512 MHz since
- [x] Same benchmarks on stock and ours (docs/own-os-performance.md)
- [x] Zero-copy video output and display overlay planes: YouTube decode at 9 % of a core (stock 12 %) (2026-12-08)
- [x] CPU idle states (TF-A) and stock clocks 1512 MHz / GPU 696 MHz (2026-12-07)
- [x] Installed on the internal eMMC: own SPL + U-Boot + TF-A, whole-disk GPT, verified full backup of stock first (2026-12-11)
- [x] Stock power behaviour (standby on mains-on, power key and IR remote start it) and quiet boot (2026-12-11)
- [x] Debloat and UI tuning: home screen without server rows, no Assistant/ad modules/camera service, background CPU limits (2026-12-11)
- [x] Benchmarks of the installed system against stock (README)

## Next
- [x] First boot over USB FEL into RAM (eMMC untouched); 2 GB DRAM, panel, HDMI-in, Wi-Fi, IR proven
- [x] Restore stock CPU/GPU clocks on mainline (1512 / 696 MHz)
- [x] Build 3 with all of the 2026-12-11 tuning built in, installed without the USB cable (one-shot update boot); boot 22 s, every decoder faster than stock (2026-12-12)
- [x] Power-off entry in Settings (build 3)
- [ ] Play Store search sign-in error after its latest update
- [ ] SELinux enforcing; our own release keys instead of AOSP test keys; deep standby with remote wake (crust on the ARISC); Bluetooth remote pairing
- [ ] Debian first-boot kit; GPU benchmark stock vs Panfrost vs closed driver
- [ ] Projector pieces for Android: keystone, picture settings, audio modes written (device tests pending); HDMI input, remote done
- [ ] Publish the reconstructed vendor driver sources after a licence review
- [ ] Upstream the HY450 board profile

## Won't do
- Overclocking (the chip family barely holds stock speed under load)
- Google TV (licensed to certified makers only; Android TV + optional Google apps instead)
