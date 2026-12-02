# Feb (factory) vs July (Projector.20250731) firmware diff (offline, 2026-12-01)

[C] means confirmed and [I] means inferred. "(May)" means the change arrived with 20250523 (see wiki/ota-20250523.md). Scripts are 00–36 and raw output is in out/ (filediff_*, three_*).

## 1. Files
| Partition | Added | Removed | Changed | Same |
|---|---|---|---|---|
| system | 3 | 3 | 166 (about 110 are odex/vdex rebuilds) | 2427 |
| vendor | 0 | 0 | 66 | 683 |
| product | 9 | 3 | 45 | 123 |

**Apps [C]** (Feb → July, May in brackets where it differs):

| App | Feb → July |
|---|---|
| Launcher | SpectraOS 1.0.03 → **MagcubicOS 1.0.04** [May: SpectraOS 1.0.10] |
| StoreOs_QZ | v20 → v31 [v30] |
| CloseDialog_QZ | 2501221520 → 2507180944 |
| HTC_Wizard_QZ | 2408261135 → 2507310937 |
| tpjz/vafocus | 4.8 → 5.8 [5.4] |
| AirPlayServer | 1.0.1.2 → 1.0.1.5 |
| HanYing cast | 3.3.0.10 → 3.3.0.17 |
| iOSUsbCastServer | 1.0.0.3 → 1.0.0.6 |
| HiFileManager | 1.0.91 → 1.1.02 |
| NFXAccessibility | 1.0.6 → 1.1.3 |
| HTC_Music | 2.9.2 → 3.0.0 |
| ExactCalculator | added |
| AtvRemoteService | removed (May) |

**Framework:** services.jar, framework.jar, framework-res, com.softwinner.tv.jar and softwinner.audio.jar all changed, mostly in May. Between May and July only PhoneWindowManager really changed.

**Native libs:**
- July only: libtvpq, tvserver, libvideo, libbootanimation, libwfdrtsp.
- May: libinput*, libmultiir, libawh265, libcdv_*, libwfd*, hdmi_cec.

**Kernel modules:** all 44 were rebuilt for kernel 00038 → 00047. Source changed only in 8188fu, 88x2bs, 88x2cu, aic8800_bsp and **aic8800_fdrv (20250104 → 20250225)**.

**Blobs:** fw_bcm40181a2.bin (May), LogoRegData.bin and database.TSE (July).

**Boot ramdisk:** init, prop.default, libmultiir, IR keylayouts, ge2d_dev.ko, vs_io_helper.ko.

## 2. Security
- **Patch level:** 2022-02-05 in both builds; the vendor patch level is empty [C].
- **SELinux:** CIL and contexts are identical. Only the precompiled_sepolicy changed, and that is a recompile [C/I].
- **init.rc (May):** added 4 root services in the shell domain: remove_oem_app, license_file_copytosdcard/copytooem (`persist.sys.license_file=1/2`) and cp_oem_config. **All their scripts are missing in July.** ueventd also sets /dev/video0 to 0777 (May).
- **replace_file.sh (July) is wider:** it now copies **everything** under `/storage/*/resource_update/oem/` into /oem as root. That can include customer.prop, `/oem/etc/init` rc files (init loads them [C]), preinstall APKs and the permission ini files. It no longer writes bootloader_a/b.
- **Properties:**
  - persist.sys.factory_test=1 and persist.htc.reload=1 (May).
  - A junk `else` line and hy.file.border=true leaked into vendor default.prop and the ramdisk.
  - Store channel is `HY260Pro_SpectraOS_cyh` (another model).
- **Backdoors are byte-identical in both builds:** wifi su, qw/qw.rc, systemmixservice/systemmix.rc, hotel_server.sh, dbgserver/rc.
- **Permissions:**
  - **CloseDialog_QZ (system uid) gains RECORD_AUDIO, INTERNET, BOOT_COMPLETED and FOREGROUND_SERVICE.** It embeds the "peasun aiopen" voice SDK and a **DeepSeek client with a hard-coded API key.** On our unit closedialog has been disabled since day 1, so this is inactive.
  - StoreOS gains BOOT_COMPLETED and FOREGROUND_SERVICE.
  - HYK_TEST gains INTERACT_ACROSS_USERS_FULL.
  - tpjz gains SYSTEM_ALERT_WINDOW.
- **Libraries:**
  - System OpenSSL, curl and libwebp are unchanged.
  - The new iOSUsbCastServer libijkffmpeg bundles **OpenSSL 1.0.2q (EOL)** and FFmpeg 4.0.
  - AirPlay's libmlicense dropped its bundled curl 7.78.0.
- **Kernel config:** July adds GCC_PLUGINS and STACKPROTECTOR_PER_TASK. STACKPROTECTOR_STRONG is on in both builds. Same GCC 5.3.1.

## 3. Functional
- **Screen-off screensaver (July):** turns the panel and fan off while the screensaver runs (`persist.screenoff.enable`) and wakes on a key. Our customer.prop sets it to 1 [I].
- **Props:** vendor default.prop sets keystone_new, keystoneAdjust.enable, focusupdn and vafocus to 1. Our customer.prop forces vafocus=0 and tpryauto=0.
- **tpjz 5.8:** adds `persist.sys.zoom_scale*`.
- **camprjspe.ini differs in July:** focal length 114.96 vs 67.0, camera USB ID 32e6:9005 vs 4098:a425, plus new fields. This looks like other optics; **Feb's version probably matches our unit** [I].
- **shortcuts.config:** July's system copy turns autoKeystone and initAngle off, but our /oem copy (both on) wins.
- **Picture quality:** only database.TSE changed (22 bytes). July's copy is **older** (2024-09-12 vs 2024-10-25). July's libtvpq/tvserver also look for `/oem/etc/tvconfig/pq_*.ini` and `/oem/panel_config.ini`, which gives us clean tuning hooks.
- **Audio:** May dropped DTS/IEC61937 passthrough. July flattens the low volume curve, but our /oem/audio_config.ini (the Feb version) takes precedence [I].
- **Unchanged:** thermal and power configs. config.ini only adds USB input and two flags.

## 4. Regressions and oddities
- The older picture-quality database.
- Lost in May: the Google TV phone remote, software video decoders and DTS passthrough.
- 4 dangling root services. cp_oem_config fails on every boot.
- The junk property line and the foreign store channel.
- The other-optics camprjspe.ini.
- The CloseDialog AI/mic code.
- The EOL OpenSSL.

## 5. For v3 (July base)
- **Keep from July:**
  - kernel 00047 and its modules (newer aic8800)
  - the PhoneWindowManager keystone and screen-off code
  - MagcubicOS, tpjz 5.8 and NFX 1.1.3
  - AirPlay without the bundled curl
  - the /oem PQ hooks
- **Back-port from Feb:**
  - database.TSE: check the CRC and A/B test it. U-Boot may load the copy from /oem first.
  - camprjspe.ini.
  - Optionally the volume curve and AtvRemoteService.
- **Remove or neutralise:**
  - CloseDialog_QZ, or at least its mic/internet access
  - StoreOS
  - the 4 dangling init stanzas
  - the new replace_file.sh
  - iOSUsbCastServer, if it isn't used
  - the junk `else` line
  - persist.sys.factory_test=1
- **Still open:** wifi su, qw, systemmix, hotel_server, dbgserver, and the 2022-02-05 patch level.
