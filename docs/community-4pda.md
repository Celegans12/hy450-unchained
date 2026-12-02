# 4PDA thread "Magcubic HY450 [Android]" (read 2026-12-01)

**Source:** https://4pda.to/forum/index.php?showtopic=1102310. The thread has 8 pages and 147 posts, dated 13.02.2025 → 21.11.2026. The first post (header) holds only a few links.

Read in the built-in browser, because plain fetches get HTTP 403. Statements below are user reports [S], with post number and date. Nothing was downloaded.

## Firmware and tools posted
| What | Where | Post | Notes |
|---|---|---|---|
| Full USB-burn IMG, "factory version" (version not stated) | Google Drive `1rYmr_fhn1FnDv6Qpl_1i_PJjTR392hTB` | #7 and #12, Satyamisme1, 15–16.02.25 | Posted as a downgrade to factory firmware. Satyamisme1's own flash **never started**. |
| PhoenixUSBPro v4.0.0 (flasher, `刷机工具.exe`) | 4PDA attachment `dl/post/32558124/PhoneixUSBPro_V_4_0_0.rar`; GDrive `19ty5ky6xrky5RyeaOer4yN6ZyCEdQbzt` | #7 | Allwinner burn tool |
| `h716m_HY450_en(MAGCUBIC)_android11_user_OTA_public_SpectraOS_feitu_hy_haiyitai_nobat_ANT_S_2024-11-16-1925_2024-11-17-1502` IMG | 4PDA attachments: `.7z.001`–`.004` (`.zip` appended to each name), an SFX `.exe`, and `step1.zip` (Allwinner USB driver, PhoenixUSBPro, `append firm.bat`) | #47, Satyamisme1, 29.04.25 | **SpectraOS build of 2024-11-16, older than our Feb factory build** (dtbo fingerprint `Projector02271120`). The name says h716m/HY450. Board `tuna_p3` is **unverified**. |
| FactoryMenu (0.0.1).apk | `dl/post/33061060/FactoryMenu+(0.0.1).apk` | #44, 26.04.25 | Vendor factory menu. Updates removed it from the launcher (#30, #32). |

**Our view:**
- We already hold a newer, verified July full image and our own Feb eMMC backup. The Nov-2024 image adds nothing except a third reference point.
- A full PhoenixSuit burn may also wipe the secure-storage keys (HDCP keys, serial). **Not needed; nothing downloaded.**

## Flashing and bricks [S]
- **Method:** PhoenixUSBPro with the Allwinner USB driver. Hold the reset pin-hole while connecting USB, then power on (#7, #47). The "which button" step was never clearly confirmed.
- **Brick report:** #21 (19.02.25) bricked the unit with seller-supplied firmware. Symptoms: the LED lights, the buttons do nothing, the PC sees nothing, and the SoC gets warm. No fix was posted.
- Our safer paths are in re/bootloader/REPORT.md: `reboot efex` / `reboot bootloader`, UART, FEL.

## Brightness and LCD burn-in (the main topic) [S]
- **The common failure:** brown or yellow spots on the 4.5" LCD panel after about 2 months (#66–#70, #97, #100). Heat from the LED burns the LCD. #138–#141 (Aug 2026) report a dead LED itself.
- **Community fix: turn the LED-driver trimmer resistor down.**
  - Location: through a hole drilled in the **bottom** at about 80–83 mm × 39 mm, with the resistor about 20 mm deep (#18). The source was Tony's Telegram channel.
  - Adjustment: about 20 turns **counter-clockwise**; there is no hard stop. Target about **72 W at the wall** (#92), roughly −30 % brightness (#70).
  - Result: users who did this early never got spots (#70).
  - **HY450C:** the trimmer sits elsewhere. #107 found only a shielding pad; #142 shows the internals, still with a trimmer, 20 turns.
  - One user lowered lamp power from 120 W to 100 W (#134).
- **Our software angle [C, re/vendor-apps; mainline RE 2026-12-01]:** PWM2/PB4 and the display-chip backlight commands were shown not to dim the LED on HY310-type boards, so the Lamp setting most likely does not lower LED current **Visual test 2026-12-02: Lamp 100 → 50 made no visible difference, so it does not dim the LED.** MagcubicOS "Lamp" writes `/sys/class/backlight/tv/brightness` = 50/70/90/100 (`PrjScreen.set_bright`). Whether that lowers LED current or only PWM-dims it is **unknown**. Check with a wattmeter: if it drops wall watts like the trimmer does, it is a no-drill alternative.

## Cooling [S]
- **CPU temperature:** 87–92 °C under HDMI/video in stock form (#11, #80, #94, #132).
- **A 92 mm fan on top**, blowing through holes cut in the case, works best: board ≤ 50 °C (#24, #27).
- **A rear 120 mm exhaust fan:** reports range from 92 → 64 °C (#80, AIDA) down to only about 5 °C gain (#81). On the 450C, 90 → 80 °C (#94).
- **A heatsink glued on the SoC** gives about −10 °C (#13).
- **Hot-melt-sealed rear fan with its own 12 V PSU** "solved overheating" (#145).
- **Airflow facts:** the LCD and LED are cooled by the internal blower (intake → LCD → LED heatsink). The Android board is passively cooled and separate (#81).
- This matches our hardware.md and the 105 °C throttle finding.

## Hardware and spares [S]
- **Panel:** 4.5" LCD, 40-pin, part numbers **Z4451080 -V01/-V06, Z4451080P -V09**, available on AliExpress (#97, #103).
- **Panel flex latch is fragile:** fix it with folded plastic film as a shim (#19, #23).
- **⚠ Swapping the fan and IR-sensor connectors** while cleaning killed IR power-on and USB (#41–#43). The IR receiver needs replacing. The BT remote still works once the unit is booted.
- **Variants:**
  - **HY450C:** brighter, louder, runs autofocus at every power-on, less dust-proof (#127).
  - **HY450 Max:** throw ratio 1.0:1, replaceable foam filter around the lens, about 71 °C CPU / 66 °C GPU after 2 h at 22 °C room temperature (#116). Its info screen claims "Android 14", but it is the same Android 11 platform (#105, #113).
  - **HY450 Pro:** mentioned only.
  - **Unbranded copies** are sold on Ozon.

## Software tips and problems [S], with our answers
| Problem | Community | Our finding |
|---|---|---|
| Factory / panel menu (white balance, RGB, resets) | YouTube video in #3 (youtu.be/brs-agmGhDg); FactoryMenu apk in #44; LazyMedia Deluxe can launch factorymenu and the full Android settings (#146) | Remote keys 300/298/297; `com.htc.hyk_test/.activity.MainActivity` is exported. **Key 299 can factory-reset from the factory menu.** (re/vendor-apps) |
| How to enable USB debugging (#128, unanswered) | — | About → click "Device model" 5 times → ADB toggle |
| No HDMI source at boot (#36, #72) | — | Hidden `persist.sys.default_source` (LOCAL/HDMIx). No auto-switch exists; Guard can add one. |
| Apps can't launch each other (ForkPlayer/TorrServe, #45) | — | Possibly the vendor `persist.sys.implicit_policy` (seen in StoreOS IoCs) [I, to check] |
| Launcher scrolls by itself / settings won't open (#102) | Reboot via the power menu, then spam Home → reset (#104) | — |
| Projection settings stopped opening after the June 2025 OTA (#57) | — | — |
| Slow Wi-Fi with 15 GB files (#145) | USB Ethernet/Wi-Fi adapter | AIC8800, Miracast GO excluded from 5 GHz ch36–144, power-save on (wireless.md) |
| USB HDD/SSD not detected (#13, #110) | Powered USB hub | — |
| Max useful image about 120" at about 170 cm (#35) | — | — |
| Sound is better with DRC changed (#13) | — | — |

## Security
Nothing in the thread about StoreOS, malware or telemetry. Our findings (security.md, re/malware) are new to that community.

## Other community sources (read 2026-12-01)
### FloForge "HY350 Max CleanRom" (2026-08-31), https://floforge.fr/en/articles/hy350-max-cleanrom/
**Device:** HY350 Max is an **H726, Android 14** device. Its ROMs (update.zip / NoRootUpdate / RootUpdate / stock) are **not for our H713 board**. Nothing was downloaded.

**Lessons that apply to us:**
- **OTA and the package cache.** Android caches its package scan in `/data/system/package_cache`, keyed on the build fingerprint. An OTA that keeps /data but leaves the fingerprint unchanged reuses the stale cache. Symptoms: missing apps, and Settings showing up as an ordinary app.
  - Fix: bump the fingerprint or build id, or clear the package cache at early boot.
  - Our v1c/v2 kept the July fingerprint. **Any v3 that changes /system or /product apps must bump it.**
- **Bootloader A/B partitions.** The bootloader `ab_partition_list` includes bootloader, env and Reserve0. The `bootloader` FAT also holds the panel init (gamma.tbl, LogoRegData), so missing it gives a black screen. We already fill these through custom.zip (custom-firmware.md).
- **A/B fallback in practice.** After a failed update, 4–6 power cuts about 30 s apart return the device to the old slot with data intact. This matches our BCAB try-counter finding.
- **Vendor UI updater quirks** (only relevant if we ever use MagcubicOS "local update" with an A/B zip):
  - The metadata must be stored uncompressed and be the first entry.
  - `ota-property-files` must give the payload offset.
  - The payload metadata signature is required.
  - Our Guard → update_engine path doesn't hit these.
- **IMAGEWTY per-partition checksum files** (`V<name>.fex`) are a sum32 of LE words. The case matters (`vmediadata.fex`), and PhoenixUSBPro fails with error 0x164 if a checksum is wrong.
- **Connectivity check.** The firmware's captive-portal URL is a Chinese endpoint, so Europe can show "no Internet". To check on ours: `settings get global captive_portal_https_url` / `captive_portal_http_url`.
- **Idle traffic on stock** (HY350 Max): about 35 requests a minute, to store-api.aodintech, server(2).mphotool, ota.triplesai, hmma/dxp.baidu and stat.visionular.cn.

### well0nez/magcubic-root (HY310/L018, H713, the same Hotack platform), https://github.com/well0nez/magcubic-root
- `awimg.py` is an IMAGEWTY extract/replace/repack tool that fixes the V*.fex checksums.
- **The USB-stick full flash works on these models.** Our U-Boot code confirms the path is enabled here too (re/bootloader/REPORT.md correction). Whether it preserves secure storage is untested.
- **FEL:**
  1. Hold the reset pinhole near HDMI.
  2. Connect the USB A-A cable.
  3. Plug in power.
  4. Release after about 3 s.
  
  The device shows up as **VID 1F3A PID EFE8**. PhoenixUSBPro sits at 33–40 % for a while, which is normal. PhoenixSuit 1.19 failed.
- **Local update UI:** Settings → About → System Update → Local Update with update.img.
- **`appsdisable`** disables Google boot receivers, including Play Protect. Re-enable with `settings put global start_disable 0`.
- **Settings has no launcher entry.** Open it with `am start -n com.android.settings/.Settings`.
- **Extra malware on some models** (the HY300 Pro+): `com.hotack.silentsdk` (RAT/dropper, api.pixelpioneerss.com, KKOIP/Kookeey proxy) and `com.hotack.writesn`. Neither is in our images.

## Newer firmware candidates (surveyed 2026-12-01; nothing downloaded)
- **Official magcubic-support.com/xw.** Only H726 models are listed. They use Hotack's Android 14 base on a different SoC, so the kernel and drivers can't be compared with ours.
  - HY350Max Projector_20260113.184230 (newest; Mega folder `mega.nz/folder/XUkCRTCT#…`)
  - HY300Pro+ Projector_20251107.110502
  - HY300Max Projector_20250918.114542
  - HY300Pro and HY300Ultra Projector_20250806.111734
  - HY350GT/HY300GT use `update.swu` (SWUpdate), a different platform.
  - The official USB method uses an `update/` folder on FAT32 and "hold Power until the LED goes red → blue". That is the U-Boot USB auto-update path.
- **H713 / Android 11, the same platform as ours.**
  - Our own HY450 is **Projector.20250731**, the newest HY450 build known. AndroidPCtv's "HY450 H726" page (link 22h, 2026-08-11) is the image we already have.
  - magcubic-root lists HY310 Projector.20250214 and L018 Projector.20250514, both older than ours.
  - AndroidPCtv also has H713 images for HY350/HY350 MAX (links 22f/22g, 2026-08-12), HY300 Pro (22b, 2026-08-26), HY310, and HY300/HY320. They are rooted re-uploads, and their build dates aren't stated on the pages. The links go through the 2lnks.com shortener to the file host.

### Downloaded and identified (2026-12-01)
All three are in WSL `~/fwdl/`, read-only and never flashed. The scripts are in `re/newfw/`.

| Download | What it really is |
|---|---|
| Official HY350 Max (Mega folder, `update/` folder layout) | `update.img` (2.27 GB) + `auto_update.txt`. Build **Projector_20260113.184230**, Android **14**, SPL **2024-06-05**. H726 (sun50iw15, platform `hermes`), device `adt3`. |
| AndroidPCtv "HY350 MAX **H713**" (link 22g) | **The same Jan-2026 H726 build** (identical version stamp, platform hermes). AndroidPCtv's chip label is wrong; this is the rooted re-upload. |
| AndroidPCtv "HY300 Pro H713" (link 22b) | A genuine H713 (sun50iw12, `ares`, Android 11) image, build **projector.20250506.140915**, SPL 2022-02-05. **Older than our 20250731.** |

**Conclusion:** no newer H713 / Android 11 firmware than our July 2025 build was found anywhere. The vendor's 2026 work is on H726 / Android 14 only. A comparison of the H726 vendor app and init layer against ours is in `re/newfw/`.

### Wider search for newer firmware (2026-12-01)
- **XDA "List of rooted firmware for Magcubic HY300/HY400"** (MrMarcal, Jun–Nov 2026; MediaFire folder `xrrx5n7ntokuw`) holds 10 models. What we checked:
  - **"HY450 Max"** (`HY450MAX_Root.img`, 2.11 GB, uploaded 2026-08-29): build **Projector_20260425.213643**, Android 14, SPL 2024-06-05. Platform **H726 / sun50iw15 (hermes)**, 32-bit userspace.
    - visorcraft's toolkit calls the HY450 Max "H713" and reports **Projector_20260821.111618** on a retail unit.
    - So either both chips exist under that name, or that label is wrong. The image we have is H726.
  - **"HY350 - H713"**: `HY350_user_public_en_F_chuangyihui_OTA_2024-10-25`, which is old.
  - **"HY450 - H726"**: the same as our AndroidPCtv image.
  - **Other reports:** HY320 Pro (H726) has a `Projector_20260428` build. One user says a September 2026 L018 update blocked developer options.
- **Conclusion: no H713 / Android 11 build newer than our Projector.20250731 exists in any source we found.** Magcubic's 2025–2026 work is all on H726 / Android 14.
- **New boot-mode tips:**
  - XDA, Android 11 H713: with the unit off, press **Vol+ on the remote several times, then Power** to enter FEL.
  - YuujiLab: IR **Vol+ = FEL, Home = recovery**.
- **YuujiLab/HY300-H713-Research**, deep research on our chip family:
  - UART pads, FEL with a sunxi-tools fork that supports H713
  - U-Boot RE, fastbootd patch, recovery exploit
  - **anti-rollback in Allwinner secure storage (pst)**, which affects USB-stick flashing of older images
  
  Read this before any full-image recovery.

### Full check of the MediaFire "Firmwares" folder (`xrrx5n7ntokuw`, 2026-12-01)
Every image was identified by its own build props and DT, not by its label.

| Folder label | Real build | Chip | vs ours |
|---|---|---|---|
| HY450 "H726" | **Projector.20250731.195040**: exactly our build (rooted) | H713 | same |
| HY310 | Projector.20250724.102119 | H713 | 1 week older |
| HY300 Pro "H713" (file HY300Pro+_…202507211739.img) | projector.20250506 | H713 | older |
| HY320 "H713" (custom/root) | UI_Veng.projector.20241119 | H713 | older |
| HY350 "H713" | UI_Veng.projector.20241025 | H713 | older |
| HY450 Max | Projector_20260425 | H726, Android 14 | other chip |
| L018 "H726" | projector.20251202 | H726, Android 14 | other chip |
| HY300 Pro+ / HY350 Max | not downloaded | H726 | other chip |

**Result: our Projector.20250731 is the newest H713 build in the folder.** Its sibling HY310 build is from 24 Jul 2025.

**Apps folder:**
- **`magcubic_keystone_v3.1.zip` (Marçal, Oct 2026):** a Magisk module for **H726** units. What it does:
  - stores keystone in `persist.htc.keystone.*` and syncs to disk;
  - re-applies the keystone at boot only when the live values are zero;
  - raises `manualKeystoneWidth/Height` to 500 in shortcuts.config via a bind mount;
  - turns auto-keystone (`persist.sys.tpryauto`) off on manual set;
  - tries an IDisplayConfig "transaction 36" helper dex (H713-lineage idea; our RE shows no keystone in IDisplayConfig).
  
  Its notes cite github.com/hoangphi01/hy300ultra-h726-allinone (docs/03-keystone-display.md). **Useful as a reference for Guard's persistent keystone; not installed.** Our limit is already 1000, and our SurfaceFlinger reads `persist.display.keystone_*` at start.
- **Apps zip:** `hy320_color_control.zip` (a small Magisk colour module) and `Settings_2407081136.apk` (com.htc.htcpublicsettings, another model's settings app).
- **auto_update.txt:** contains `sunxi_flash write update/update.img firmware`. This is the U-Boot USB-stick flash path.

## XDA "[BETA] Android TV and Root Tutorial for AllWinner H713 projectors" (thread 4744020; 8 pages, Jun 2025 – Nov 2026; read 2026-12-01)
Statements are user reports [S] unless marked otherwise.

**Firmware**
- **H713 projector.20250922.093247** (HY300 Pro+, channel `HY200Pro_en_MagcubicOS_public_EMMC_cyh`) is on Mega folder `KFtFWbwT` (luca4345, Nov 2025). It's **newer than our 20250731**. Downloaded for driver comparison only.
  - Another user (Jan 2026) says it's the last H713 build they know of.
  - HY310 stock `Projector.20250724.102119` is on a GDrive from Magcubic support.
- **H726 builds:** HY300 Pro+ `Projector_20251107/20251204/20251229/20260116` (Bluetooth remote), HY450C `Projector_20251225` (H726-android14-v1.0, aic8800d80, MagcubicOS 1.0.13). On H726, Magisk patches **init_boot**, not boot. The thread's "Android TV" Magisk modules **bootloop Android 14**.

**Security reports, unverified**
- luca4345 on the HY300 Pro+:
  - DNS-tunnelled traffic;
  - logcat entries showing Wi-Fi disconnects and random Wi-Fi tries with "pixie" attacks;
  - port hopping and enumeration of other LAN hosts;
  - vendor admin panels with weak credentials;
  - an injectable report endpoint;
  - EventUploadService logs in `/sdcard/com.htc.eventuploadservice` that include deviceId=MAC and the serial.
  
  **Not reproduced by us.** Our module blocks those hosts, and EventUploadService is hidden.
- `com.hotack.silentsdk` is present on some HY300 Pro+ units: analysis at github.com/zane-programs/hy300-malware-analysis.
- A `sys.camera.facedetection` prop, plus two UVC camera configs (srgneisner/hy300-linux-porting `tmp_random_findings/camera.cfg`).
- **Some later H713 board revisions have secure boot fused** (secure_type=1). Unsigned boot0/boot1 is rejected, so they can't be reflashed or recovered by the community.
  - **Ours is not fused**: an unsigned boot0 boots and toc0 is a placeholder (re/bootloader/REPORT.md).

**Root and adb tricks [S]**
- **ADB root without flashing:** append `ro.adb.secure=0`, `ro.debuggable=1`, `ro.secure=0` and `service.adb.root=1` to **`/oem/customer.prop`** (init loads it), then reboot.
  - This is also an **attack path**: anything that can write /oem gets root adb at the next boot.
  - → module v1.3 should make /oem/customer.prop tamper-evident or read-only, and Guard should watch it.
- **Older H713 builds were userdebug/eng.** Current builds are user, but `/dev/block/mmcblk0` is world-readable on many units.
- **`echo N > /sys/class/prj/bl_duty`** is said to dim the LED on the HY350 Max (H726), but **reboots an HY310 (H713), which matches our NULL-deref finding. Never use it on ours.**
- **Recovery/fastboot:** `adb reboot fastboot`. One model's key combo: hold the power button while reconnecting power, release, then hold 10–15 s.
- **Rooting tips:** flash stock, then `fastboot flash` the Magisk-patched boot. If imgRePacker fails on 0x403 headers, use imagewty-tool (github.com/uictorius/imagewty-tool).

**FEL [S]**
- Pinhole under HDMI, or IR Vol+ spam after power-on. Unplug USB 5 V first, or the board stays half-powered.
- SoC id **0x1860** isn't in stock sunxi-tools. Use the patches at github.com/shift/sun50iw12p1-research (`H713_FEL_FIXES_SUMMARY.md`) or **xfel**.
- PhoenixUSBPro reports errors better than PhoenixSuit. Use USB 2.0 cables.

**Hardware claim [S]:** Wi-Fi is really Wi-Fi 5 1x1, not Wi-Fi 6.

**Projects on our SoC**
- **raffaeledf9/ReHY320:** HY320, H713 tuna_p3, Android 11. A full vendor-package audit and a way back to stock. Closest to our work.
- **lolmam/HY300-H713-Research:** eMMC-dump root and fastboot; moved between builds by flashing super.
- **well0nez/allwinner-h713-linux:** mainline Linux plus an open boot chain (SPL, TF-A, U-Boot); HY310 verified.
- **shift/sun50iw12p1-research**, **srgneisner/hy300-linux-porting**, **xboot/xfel**.

## probonopd/china-android-tv-deshittify (HY310, H713, Android 11, Projector.20250724 and 20250214; commit c91bf2b, 2026-11-12; reviewed 2026-12-01)
This is the closest public project to ours. A read-only clone is in WSL `~/fwdl/repos/deshittify`; nothing from it was run. Statements below are theirs [S] unless marked.

**Corrections and conflicts with our notes**
- **hyk_test: disable it, don't hide it.** Hiding it (.replace) broke Bluetooth-remote reconnection after reboot in their tests. Disabled-but-present works. Hide uid-1000 packages one at a time and test the remote after each.
- **Keystone persistence:** they say SurfaceFlinger itself writes `persist.display.keystone_*` on every 1050 call. Our libsurfaceflinger imports property_set/SetProperty [C], so that is plausible.
  - Our earlier "[I] probably doesn't survive reboot" is now **disputed**; verify on the device.
  - Their rules: also write `persist.htc.keystone.*`; clamp each value ≥0 and value + opposite ≤1000; refuse while `tpryauto`/`tpryxcrt` is on.
- **qw:**
  - Its root socket is `/dev/com.koushikdutta.superuser.daemon/server` (0777); any uid gets root through it.
  - TCP 65528 belongs to **dbgserver** (register, i2c, spi and file access, unauthenticated), not qw.
  - `getprop init.svc.qw` is unreliable after a kill; check with `pidof qw`.
  - Our service.sh stops qw only after `sleep 20`. **v1.3 must stop it first thing.**
- **Sleep/screen-off = vendor standby.** KEYCODE_SLEEP, goToSleep and screen_off_timeout drop the unit off the network within seconds, and it sometimes cold-boots.
  - Guard's power menu: offer shutdown and reboot only.
  - Sleep timer: use shutdown.
  - Set screen_off_timeout to its maximum.
  - Fan, lamp and LED share one switch (PB5). **Correction 2026-12-02:** that switch IS a safe "picture off": the vendor screen-off screensaver cuts it via `fan2power=0` and the driver pauses the fan watchdog while it is off (see reverse-engineering.md).

**Reusable mechanisms**
- **tvserver HIDL** (from their Feb build; check against our July build):
  - 0x66/0x67: PQ types 1–5
  - 0x68/0x69: picture mode
  - 0x8c/0x8d: installation mode (type 3), plus `persist.sys.panelvalue`
  - 0x98/0x99: power-on mode
- **HDMI:** TvView tuned to the passthrough URI of HW1–HW3 inputs (`com.softwinner.awtvinputservice`); no root needed.
- **USB audio:** uncomment `<xi:include href="usb_audio_policy_configuration.xml"/>` and give the USB port a fixed stereo profile, via a Magisk overlay (label `vendor_configs_file`). **Our July file has the same commented-out include, and `audio.usb.default.so` is present** [C].
- **Audio mode:** `audio_mode=0..3`. HAL readback is unreliable, so store the value in the app.
- **BT speaker mode:** broadcast `android.intent.switch_bt_speaker --ez changetosink`.

**Recovery lessons**
- Restore boot with `fastboot flash boot_a`. A raw FEL or dd write lands on disk but never runs.
- Never put a timeout on `fastboot flash`.
- FEL eMMC-as-USB-disk backup: well0nez sunxi-fel plus `u-boot-installer.bin`. Kill udisks/devmon first, or they auto-mount ext4 read-write mid-dump.
- Before any write, check the secure-storage identity hash at LBA 12288.
- `/oem` is fsck'd every boot and mounted `errors=panic`, so a damaged /oem stops boot.

**Extra hardening and IoCs (unverified, community-sourced)**
- **Domains:** pixelpioneerss.com, thedynamicleap.com, smartinnovate.net, net2fast.com, srafx.com, syslogcollector.com, sda-1.xyz.
- **IPs:** 79.127.216.89, 107.151.220.86, 207.166.169.133, 38.55.17.113.
- **Packages to watch:** com.me.cash5, com.android.umanalytics.yiyou, com.android.sysapp, com.google.adtest, com.hotack.writesn.
- **Path:** /system/xbin/sysu.
- **Privacy settings:**
  - location off;
  - `wifi_scan_always_enabled`, `ble_scan_always_enabled`, `assisted_gps_enabled`, `wifi_wakeup_enabled` and `network_recommendations_enabled` set to 0;
  - `assist_structure_enabled` and `assist_screenshot_enabled` set to 0;
  - `send_action_app_error` set to 0;
  - captive-portal URLs changed;
  - `bmgr enable false`;
  - `pm revoke` of location, mic and camera for non-system apps.
- **Extra disable candidates:** com.toofifi.lineserver (USB cast: mic, write-secure-settings, boot start), com.htc.samescreen, com.htc.screensaver, com.mobisystems.office, com.htc.clearmemory, org.chromium.webview_shell.

## ⚠ IR factory-wipe at power-on (our U-Boot, confirmed 2026-12-01)
**Never spam HOME or VOL+ on the remote while the projector is starting.** Three presses within 3 s make U-Boot factory-reset the unit and wipe /data. That removes Magisk, root, Guard and all apps. Details are in re/bootloader/REPORT.md, correction 2.

The community "Vol+ for FEL" tip and the 4PDA "spam Home → reset" fix both trigger this. On ours, FEL is only reachable through `reboot efex` or the pinhole.

## YuujiLab/HY300-H713-Research (0cbcf96, 2026-11-15; reviewed 2026-12-01)
The board is HY200_QZ713DF_A1 with 1 GB DDR3 at 624 MHz, an 8 GB eMMC and a 4.9 arm64 kernel, so **board-level details don't transfer to ours**.

- **Board:** UART 3.3 V 115200 8N1. Their photo shows a GND/RX/TX row at the board edge below the USB-A port. Look for something similar on ours; there's no guarantee. There's also a FEL/"UBOOT" button under HDMI.
- **FEL:**
  - Their SoC id is 0x1855; 4PDA/XDA say 0x1860. Read ours with `sunxi-fel version`.
  - fes1 sits in SRAM at 0x10C000 (DRAM magic at 0x10C340), U-Boot at 0x4A000000.
  - Their fes1 carries 1 GB DRAM parameters, so **never use it on ours**. Build fes1 from our own boot0.
- **Fastboot oem unlock:** needs the last byte of FRP set to 1, then writes the secure-storage keys `fastboot_status_flag` and `device_unlock`.
- **Patches:** a fastbootd patch (`GetDeviceLockStatus` → 0) and a recovery patch (NOP the payload check). Both are build-specific and not needed by us.
- **USB burn sprite tips:**
  - Cold power-cycle.
  - Use a USB 2.0 stick.
  - "Verify error" means a corrupt copy.
  - No progress bar means boot-resource is gone, but the flash still runs.
- **Anti-rollback:** their "must be newer" claim is **wrong for our U-Boot**. Only an equal version is refused (see the REPORT correction).
- **Contradiction:** they say `/system/bin/wifi` roots only from the UART shell. We measured uid 0 over ADB. It's neutralised either way.

## well0nez/allwinner-h713-linux (mainline, efc7719, 2026-11-23; reviewed 2026-12-01)
- **Status:** Linux 6.18 plus about 378 patches, Debian 13 + Kodi (v0.97-beta).
  - **Works on HY310/HY300PRO:** eMMC, USB, Wi-Fi AIC8800D80, BT, IR, panel (via the vendor MIPS display.bin plus their afbd KMS driver), HDMI-in up to 4K30 with HDCP, audio, panfrost GPU (150–600 MHz at 960 mV), cedrus VPU (no AV1), thermal, fan stall power-off, focus/autofocus, keystone, cpufreq 480–1296 MHz.
  - **Left out:** suspend (PSU whine).
- **Our HY450 is essentially an HY310.**
  - Identical: display.bin, every TSE file, display_cfg, LogoRegData and panel_config; fan, motor, IR and Wi-Fi pins.
  - **Differences:**
    - 2 GiB DRAM (boot0 para1 0x1104 / para2 0x08000000, vs 1 GiB on all their boards). 2 GiB is untested.
    - STK8BA53 accelerometer (theirs: SC7A20).
  - Not supported today. Their installer refuses unknown boards and replaces Android completely; there's no dual boot and no SD slot.
- **Safe use for us:** their read-only `u-boot-h713-probe.bin` over FEL, then `ums` + `dd` gives a full eMMC backup from RAM.
- **Reverse-engineering knowledge:**
  - PPU base 0x07001000 (GPU 0, TVFE 1, TVCAP 2, VE 3, AV1 4).
  - PLL_GPU stock is 600 MHz.
  - PQ registers at 0x05001000–0x050015FC (brightness, contrast, saturation, hue, sharpness).
  - Gamma is nine 3×1024 curves in ProjectID_0x0030.TSE.
  - THS at 0x02009400, calibration at SID+0x14.
  - **PWM2 on PB4 does NOT dim the LED.**
- **⚠ CPU OPP finding (cstenger, patch 0055):**
  - The vendor `sun50i-operating-points` parser reads a 2-byte speed cell, so no `opp-microvolt-0x000Bxxxx` bin key can ever match.
  - The plain values are used instead, and **those are 0 µV for 1104/1320/1416/1512 MHz** in our sunxi.dts too.
  - So 1.512 GHz may run with no defined voltage. 1416 MHz was seen corrupting memory under long GPU/display load.
  - **This is one more reason to cap the CPU at 1392 MHz (1.10 V, defined) or 1296 MHz.** Verify the actual vdd-cpu at 1512 on the device.
- **Other numbers:**
  - GPU stable at 600 MHz.
  - Mainline thermal trips are 75/85 °C passive (vendor: 105 °C).
  - Fan 4860 vs our 2430 rpm is the same fan counted at a different pulses-per-revolution.

## Hen-Dricks/HY300-Ultimate (4a5dcfa, 2026-07-16; checked 2026-12-01)
**Not our platform.** It's an HY300 built on a **Rockchip RK3326** running Android 12, with a different OEM stack: `com.shzhtxcz.txbox.launcher`, `com.rockchip.itvbox`, `com.bozee.usbdisplay`. There is no Hotack/htc, toofifi, aodintech or triplesai software in it.
- It's largely a bilingual "book" skeleton plus automated reports: partitions, performance baseline, security posture.
- Nothing in it applies to the H713 or our firmware. It does show that the name "HY300" also covers Rockchip units.

## well0nez/magcubic-root (rechecked 2026-12-01)
It still holds only the README and `awimg.py` (1 commit). Everything useful from it is already recorded above (USB-stick flash, FEL, V*.fex checksums, debloat list).

## florentineprinzessinzusachsen/badbox-h713-projector (b8bcdbd, 2026-09-27; reviewed 2026-12-01)
**Their device:** Wielo/Atongmu AT-M269. ASHD OEM firmware `h713m_tuna_p3 eng.work3.20251208`, with ADB on tcp/5868.

**Their findings:** the BadBox 2.0-class chain.
- Dropper: `com.android.umanalytics.yiyou` (alias `.kege`).
- Loader: `plugin.jar` with `com.hs.p`/`com.hotota` and encrypted `.rf` modules.
- Residential-proxy modules SKN0041/0054/0058/0061: `com.ad.proxy`, `com.szns.sdk`, `com.link.core`, VpsSdk/Kookeey.
- Other apps: `com.google.adtest` (= `com.fotas.wanapp`), AshdSysApp, AshdSettings.
- **⚠ The clone at `~/fwdl/repos/badbox-h713-projector` contains live samples. Keep it isolated; never copy it to the device.**

**Our firmware [C, string sweep of all 132 APKs/JARs + binaries in our July images]:**
- None of their dropper, loader or proxy components and none of their C2 domains/IPs are present.
- `device-audit/packages.txt` has none of their packages, and every package has `installer=null`.
- **Shared OEM base:** appsdisable, gmsopt, systemmixservice and its libs are byte-identical to theirs. `qw` and NFXAccessibility are near-identical. Both firmwares spoof ADT-3.

**New for us [C]:**
- **NFX accessibility:** `DisplayContent.enableNfxAccessibility` turns on the NFX accessibility service and overwrites the whole `enabled_accessibility_services` setting. Any other enabled service is silently dropped.
- **Baidu MobStat:** MagcubicOS embeds the Baidu MobStat SDK (hmma/dxp.baidu, already blocked) and a `libcuid` device-ID helper.

**Their loader uses DNS-over-HTTPS** (dns.google, cloudflare-dns, doh.pub, 223.5.5.5), so a hosts file alone can't stop that family; an IP/egress firewall is needed.

**Optional extra indicators (not present in ours):**
- **Domains:**
  - ishanghd[.]com (ty/isdownload/wjtysj), api.loritor/nizero/eviceh/pechlo/logobi[.]cc, api.kookjar[.]com, hgsdkszns[.]com
  - dporder.midrouterx[.]com, dw4y.mmavlino[.]com, zx8c.llvyomi[.]net, zxn5.p2f7mjhv.eu[.]cc, random.vivosoc[.]cc
  - codedevapp[.]com, live.sz-cloudmedia[.]com, seed-info.oss-ap-southeast-1.aliyuncs[.]com, seed-1303252866.cos.na-siliconvalley.myqcloud[.]com
  - umeng/yunos/baidu telemetry hosts
- **IPs:** 43.173.127.241, 43.135.136.224, 43.159.148.198, 43.130.60.175, 45.43.57.99, 165.154.135.52, 152.32.240.141; UDP/8080 to 43.153.12–80.x.
- **Paths:** `/data/data/*/code_cache/.hs/.file/.rf/*.rf`, `*/cache/plugin.jar`, `*/files/apps/*.apk`, `/data/mediadrm/IDM1013/L3/`.

**Checks to add to Guard / ioc-check.sh (read-only):**
- `pm list packages -i -3`: flag installers other than null, vending or com.htc.*.
- Look for `.rf`, `plugin.jar` and `/.hs` files under /data/data.
- `netstat -tnp`: flag any app holding many connections to public IPs.
- `enabled_accessibility_services`: should be only NFX or empty.

**Their backup and ADB tricks:**
- Gzip the `dd` dump in resumable 256 MB chunks.
- Hash partitions on the device and compare with the image.
- Switch USB0 to device mode via sysfs `usb_device`.
- `echo adb_keepalive > /sys/power/wake_lock` before sleep (untested on ours).
