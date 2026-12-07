# Security findings

## Malware / unwanted packages on this unit [C]
| Package | What it is | State |
|---|---|---|
| `com.htc.storeos` (StoreOs_QZ) | Vendor app store with a **server-controlled silent install/uninstall/auto-launch** channel (system uid, `pm install`). Not a known BADBOX/Triada loader: no dex loading or proxy code (static RE 2026-12-01, `re/malware/`). Stock v31 used plain HTTP; the v46 self-update (13:32 on 2026-11-30) uses HTTPS to `store-api.aodintech.com` | **disabled**, /data/app update uninstalled |
| `com.htc.htcotaupdate` | Vendor OTA updater, plain HTTP `ota.triplesai.com:8080` (+ `otaapi.`, `139.199.190.220`) | **disabled** (briefly re-enabled 2026-11-30 to download the update) |
| `com.htc.expandsdk` | **Adware**: TCL VAST ad SDK (`euads-o.api.leiniao.com`) plus ad dialogs from `pb-api.aodintech.com`, fired on Home key and screensaver. No plugin or dex loading found (static RE 2026-12-01) | **disabled** |
| `com.htc.eventuploadservice` | Telemetry: app usage (package, run time), boot time, serial, MAC to `event-api.aodintech.com/report` | **disabled** |
| `com.htc.closedialog` | Vendor helper. The 2026-11 review found no endpoints in its code | **disabled** |
| `android.rockchip.update.service` (UpdateService_L010) | **Second updater**, disguised name (the device is Allwinner, not Rockchip) | **disabled** by HY450 Guard (2026-11-30) |
| `com.android.toofifi` (HanYingH713TVApp_HY) | Toofifi/mphotool **screen-casting receiver** (AirPlay/DLNA/Miracast). Has its own self-updater over plain HTTP (`server.mphotool.com:8680`, MD5-only check) | enabled. Disabling it only kills wireless casting [I] |
| `com.htc.screensaver` | Vendor screensaver (an ad SDK on related models) | enabled |
Disable with `pm disable-user --user 0 <pkg>`. Undo with `pm enable <pkg>`.
**No `com.hotack.*` (residential-proxy SDK) installed** [C]. StoreOS can pull it at runtime [S].

## Backdoors / weaknesses [C]
- `/system/bin/wifi`: setuid-root su (`wifi 0 id` → uid 0).
- `qw` root daemon (koush Superuser-style), started by `qw.rc` as root.
- `/dev/block/mmcblk0` ships as **0666** (any app can read or write the whole eMMC). **Now 0660 via HY450 Guard** (reapplied every boot).
- SELinux permissive. ADB over TCP 5555 available.
- **Platform signed with the public AOSP test key** (SHA-256 `C8:A2:E9:BC:CF:59:7C:2F:…:19:2A:B8`). Anyone can sign a system-uid app.
- **OTA signed with the public AOSP testkey** (`A4:0D:A8:0A:…:1B:F5:DC`), and `otacerts.zip` trusts only that. Combined with plain-HTTP OTA delivery, anyone on the network path can push firmware.
- Boot scripts `appsdisable` and `gmsopt` only disable Google boot receivers once. They don't re-enable our disabled packages.
- About 18 listening ports, mostly casting (AirPlay/DLNA/Miracast).
- The firmware/kernel builder is `hotack` (same name as the proxy-SDK vendor).

## Framework and core-binary mods (July build, offline RE 2026-12-01) [C]
Scripts and raw output: `re/framework/` (x1–x24.sh, *.out). Decompiled July jars are in WSL ~/ota-work/julyx/fwjadx.
- **Patch level 2022-02-05 is roughly honest, and 3.5 years old.** The Jan and Feb 2022 fixes are present (libbinder "203847542", UsageStatsService.shouldDeleteObsoleteData). The May 2022 fixes are missing (Slice verifyCaller, PackageInstallerSession "219044664"), and so are the Jan 2023 ones (AutomaticZenRule.MAX_STRING_LENGTH, UsbDeviceConnection.queueRequest). The mainline APEXes are all version 300000000 (factory, never updated). libwebp CVE-2023-4863: unpatched [I].
- **adbd (`com.android.adbd/bin/adbd`, also in Feb) has a vendor property, `hotack.adb.root`.** When it is "1", adbd keeps root even though ro.debuggable=0. Nothing in the image sets it. ro.adb.secure=1, no /adb_keys, and AdbDebuggingManager/UsbDebuggingActivity are AOSP, so there is no auth bypass.
- **PrjScreen whitelists:** grant_permission_apps.ini → PermissionManagerService grants **all install-time permissions, signature ones included**, to the listed packages (com.htc.hyk_test, dangbei launcher/appstore, hisilicon.explorer, katniss, bestv, baidu input, mxtech, TvdVideo, tv.fun.tvupgrade). allow_skip_permissions_review.ini → BroadcastQueue/ActiveServices skip the legacy-app permission review. porvider_whitelist.ini plus hard-coded `com.htc.storeos.fileprovider`/`com.hisilicon.explorer.fileprovider` → UriGrantsManagerService lets system-uid grant these URIs. /oem copies take precedence. `/system/etc/unknow_source_whitelist.ini` exists, but no reader was found.
- **Unprotected receivers in PhoneWindowManager:** com.htc.hotel_server_run (root copy), com.htc.set_fan_power (fan off), com.htc.replace_ok/hotel_server_completed (toast only). Protected: hotack_keystone, projective_mode, switch_bt_speaker, system.exception.show.
- **Other changes:** ProcessRecord broadcasts implicit `com.intent.AppAliveTime` (foreground package and time, no permission); StatFs fakes the total storage when persist.sys.fakestorage=1 (persist.sys.romsize GB); ActivityStarter lets com.allwinnertech.platinum.media start activities from the background; ProcessList sets persist.sys.cts when a CTS process starts; PWM launches packages named in persist.sys.*_package/_class from keys.
- **May→July framework change:** PWM keystone only.

## Network endpoints seen [C]
From static RE (2026-12-01) [C]: `event-api.aodintech.com/report` (EventUploadService), `pb-api.aodintech.com` (ExpandSDK ad dialogs), `euads-o.api.leiniao.com` (TCL VAST ad SDK inside ExpandSDK), `ota-api.aodintech.com/upgrade/check` (StoreOS v46). `event-api.` and `euads-o.api.leiniao.com` were missing from the hosts module.
`ota.triplesai.com:8080`, `otaapi.triplesai.com:8080`, `139.199.190.220:8080` (OTA), `package-1254066680.file.myqcloud.com` (OTA files), `store-api.aodintech.com` (StoreOS + SpectraOS), `api.ipdatacloud.com` (IP geolocation), `server.mphotool.com:8680` / `server2.` (casting licence + updater), Tencent `111.230.36.x:8080`, `119.28.17.161`, AWS `3.12.169.56:8680`.
**To do:** block these at the router, or isolate the projector on a guest/IoT network.

## Research references [S] (checked 2026-11-30)
- maximilian-sh/hy350max-badbox-removal (incl. `devices/hy450max/`, PR #4 merged 2026-11-28)
- Kavan00/Android-Projector-C2-Malware
- HUMAN Security BADBOX 2.0

## Casting suite (offline RE 2026-12-01, `re/casting/`)
- **toofifi (com.android.toofifi, system uid, platform test key) accepts unauthenticated LAN remote-control commands** on TCP 7889 / UDP 6889 [C]. The dispatch path `c.c.e.d.if` → `m3968` has no PIN, session or IP check. Commands: 195 key injection (HOME/BACK/DPAD/MENU/VOL/ENTER via `Instrumentation.sendKeySync`), 196 multi-touch injection anywhere, 197 text into the focused field, 38 launch any package, 37 and TCP 10013 installed-app list. 20 = `reboot -p`, but that is off in this flavour (`supportRemotePoweroff=0`). Mirror-control (cmd 8) uses screen capture with `autoProjectionPermission=1` and streams on TCP 10008/10012 [I]. **Fix: firewall these ports or disable toofifi.**
- The PIN check (cmd 180) only returns a result; it does not gate other commands [C]. The AirPlay PIN is a random 4-digit code, used only when the user turns it on (`airplayPincodeType=1`) [C].
- Self-updater: `server.mphotool.com:8680/MPAPI/System/CheckUpdate?req_mac=<MAC>` over plain HTTP. It downloads `app_download_url`, checks only the MD5 the server supplies, then does a **silent PackageInstaller install as system** [C]. An on-path attacker gets system-uid code execution.
- AirPlay (libexplay) embeds Mongoose 6.15 (CVE-2019-13503 and others), mDNSResponder (engineering build, Mar 2025), libplist and shairplay-style RAOP/FairPlay code [C]. ijkplayer uses FFmpeg ff4.0 (ijk0.8.8, 2021) with OpenSSL 1.0.2q [C].
- Cast+ (process com.huawei.connection, TCP 62110 / CoAP 5684) pairs with a HiChain PIN (AUTH_MODE_GENERIC) [I]. DLNA = Cling + Jetty 7.0 on an ephemeral port plus SSDP 1900, no auth (as the UPnP standard allows) [C].

## SELinux is permissive (measured 2026-12-02) [C]
- `getenforce` = **Permissive**, `ro.boot.selinux=permissive`: the vendor_boot cmdline flag is honoured on this user build. Our earlier assumption (enforcing) was wrong.
- **Consequence:** every "who can reach X" statement based on SELinux in our reports is void. Only Unix file modes protect devices and files. The world-writable nodes (/dev/hidtvreg, cpu_comm, demux, sunxi_memremap 0777; mcu_comm 0777; cedar_dev/cedar_go, sunxi_smc, mali0 0666) can be opened by **any app**, including ordinary untrusted apps. That means physical-memory read/write, i.e. full device compromise, from a normal app.
- **Mitigation:** module v1.3 `lock_nodes` (system:media / media:camera 0660). At idle only root tvserver holds cpu_comm/mcu_comm, so it is low-risk; it becomes the top-priority test. /dev/mali0 must stay 0666 (every GL app); the Mali CVE fixes cover it.
- **Enforcing is not an option yet:** about 116 would-be denials in 8 minutes from system_server, system_app, tvserver, composer, audio HAL, sensors HAL, init/kernel on /oem, netd (device-audit/selinux-check.txt). OTA v3 keeps `androidboot.selinux=permissive`. Writing the missing policy is a separate project.
- **Offline study 2026-12-02 (`re/selinux/`, nothing installed):** 47 distinct denial pairs, none allowed by the July CIL (so the live policy matches the files) [C]. About half are harmless or even wanted (sysfs/proc "create" of missing files, `chmod 777 /oem`, the :14035 console socket, appsdisable/start_app.sh which are no-ops here) [C/I]. Real breakage: IR remote key tables (multi_ir on /oem), lmkd whitelist, lamp/fan with the screensaver and GPIOs (system_server on `/sys/class/prj`), autofocus (vafocus CameraGpio), voice-remote config (audio HAL), BT-speaker toggle. Draft `re/selinux/sepolicy.rule.draft` (validated against the CIL) covers them with read-only /oem grants, new types `hy450_sysfs_prj`/`hy450_sysfs_ro` (module must chcon the nodes) and no grants to apps. Vendor property *writes* are left to `resetprop` in the module, because property contexts can't be changed from Magisk [I].
- **Biggest gain of enforcing [C policy, I runtime]:** Android 11's property service checks only SELinux, so while permissive **any app can set any non-ro property and `ctl.start`/`ctl.stop` any init service** (vendor root triggers, `hotack.adb.root`, `sys.powerctl`). Enforcing closes that class; the policy gives untrusted_app none of them. Proof test (not run yet): `adb shell setprop persist.vendor.dbgserver 0` succeeds with a `permissive=1` denial.
- **priv_app may open `dtv_device` (hidtvreg, demux, sunxi_memremap) under the policy [C]**, so `lock_nodes` stays needed even when enforcing.
- **Correction 2026-12-05 [C]:** the HDMI-in path is *not* root-only. The vendor TV input service (package `com.softwinner.vis`, process `com.softwinner.awtvinputservice`, app uid 10009, groups 3003/9997 only) opens `/dev/sunxi_memremap` when a signal starts (`HVIS_Start`); under `system:media 0660` it failed with errno 13 and the HDMI picture stayed black (signal, resolution and audio were fine). Module v1.3.1 makes that uid the owner (`10009:media 0660`, uid read from packages.list at boot); every other app stays locked out. Verified with a laptop on HDMI2.
- **Plan:** switch enforcing at runtime, never via the cmdline: rules live in permissive first, then a 10-min manual window, then `setenforce 1` after boot_completed with a PID watchdog, then `setenforce 1` in post-fs-data (before zygote, so no app ever runs permissive) with a boot counter. A reboot always returns to permissive while the cmdline flag stays. A late switch does not revoke fds/sockets opened while permissive, so it does not test service start-up.

## /oem is a world-writable boot-config partition (measured 2026-12-02) [C]
- `/oem` = `media_data`, **FAT, mounted rw with fmask=0000/dmask=0000**, so every file and directory is effectively 0777. init.rc additionally does `chmod 777 /oem` in `on post-fs-data`. The vendor's own commented-out line in init.sun50iw12p1.rc would have mounted it `ro`.
- **init loads `/oem/customer.prop` (system properties) and `/oem/etc/init/*.rc` (services, as root) at boot** (strings in /system/bin/init; also ueventd and hotel_server.sh reference it). `/oem/etc/init` doesn't exist yet. With SELinux permissive, **any app can create it and get a root service at the next boot**, or add `ro.debuggable=1` / `service.adb.root=1` to customer.prop.
- Also read from /oem: IR remote tables (`/oem/keylayout/customer_ir_*.kl`, by multi_ir), input keylayouts (`/oem/usr/keylayout/`: Generic, the BT remote `Vendor_1d5a_Product_c081.kl`, sunxi-keyboard), lmkd_whitelist, bootlogo/bootanimation, shortcuts.config, preinstall/.
- **Normal-use writers: none found.** No file changed in 3 days. init writes `hdcp_flag` only on `persist.sys.finish_burn_hdcpkey=1` (factory). `gsensor_data` (gravity calibration) is empty and never written.
- **Mitigation (module v1.3, opt-in `oem_ro`):** remount /oem read-only in post-fs-data, before apps start. Guard's health check and the module's watcher now flag root-ADB lines in customer.prop, a planted `/oem/etc/init`, and a read-write /oem.
- `sunxi-keyboard.kl` (front-panel buttons) maps 0x2f1–0x2f4 to PRJ_STRESS_TEST/PIC_TEST/FACTORY_RESET/FACTORY_TEST. That needs physical access; not changed yet.
- **Correction 2026-12-02: one component does write /oem in normal use.** The audio HAL (`audio.primary.ares.so`) saves every volume step to `/oem/audio_config.ini` (`save_path_volume`) and then applies the saved `speaker_volume` (`Set_Volume index`). With /oem read-only the save failed silently, so the volume stuck at the stale 60: the slider moved, but the sound never changed. Mute still worked (it is applied in AudioFlinger). A copy in `/data/vendor/tvconfig/` (listed in the HAL's strings) is NOT used for saving [C, A/B test].
  - **Fix in module v1.3:** post-fs-data keeps the file in `/data/vendor/hy450/audio_config.ini` (audioserver:system 0660), bind-mounts it over `/oem/audio_config.ini`, and only then remounts /oem read-only. Verified: volume steps apply index 3/2/3/4 again, the value persists, /oem stays read-only.
  - Lesson: "no recent mtime" is not proof that nothing writes a file; only an A/B test is. Other /oem files referenced in vendor apps (bt_list.ini, config.ini, ryx_*.bin, sensor_calib, hdmi_lang.txt, clear_white_list.ini) were checked in code and are only read.

## systemmixservice neutralised (2026-12-02) [C, re/systemmix/ + device-audit/systemmix-*.txt]
- **What it was:** binder service `softwinner.systemmix` (descriptor `com.softwinner.ISystemMixService`, Allwinner SDK `vendor/aw/public/framework/systemmix`), running as **root** (class main, oneshot). `onTransact` only checks the interface token: **no caller uid/permission check, no path or key filtering**.
  - Methods: getProperty; setProperty (any property incl. ctl.*, persist.*, sys.powerctl); getFileData (read any file); putFileData (create or overwrite any file); mountDev/umountDev (mount any fs, flags chosen by the caller); deleteFile; renewName; makeDir 0777; canRead/canWrite; setBootAnimation; setBootLogo/exportBootLogo (/Reserve0).
  - Vendor policy lets all appdomain call it, and the device is permissive, so in practice **any app had a root file/property gateway**. The same libraries ship in the badbox sibling firmware.
- **Users:** none. No firmware APK/JAR/dex or native binary references it (the Java bridges `com.softwinner.SystemMix/AdManager` don't exist in the build). On the device the only binder reference was servicemanager (pid 2192); none of the 5 third-party apps or /oem/preinstall reference it.
- **Fix (module v1.3):** `system/bin/systemmixservice` stub (`exit 0`, magic-mounted before class main) plus a `ctl.stop systemmix` fallback at boot and every 60 s. Verified after reboot: `service check softwinner.systemmix` → not found, init.svc.systemmix=stopped, no crashes. Only side effect: `mediasw.stopscaner` is no longer toggled by its mount API (it was unused).

## Property service and init services are open to apps while permissive (2026-12-02) [I strong, re/selinux/REPORT.md]
- Android 11's property service checks only SELinux, so in permissive mode **any app can set any non-ro property and `ctl.start/stop` any init service**.
- **Mitigation for the dangerous services:** every vendor root service an app could start is now a stub in module v1.3: qw, systemmixservice, hotel_server.sh, replace_file.sh and **dbgserver** (`system/vendor/bin/dbgserver` = idling `sleep`, because init restarts this non-oneshot service when it exits; the 60 s loop stops it when running/restarting). Verified: `setprop ctl.start dbgserver` → nothing listens on 65528.
- Remaining exposure (e.g. `hotack.adb.root`, `sys.powerctl`) needs SELinux enforcing; see re/selinux/REPORT.md (staged plan).
- **Proven 2026-12-02:** unprivileged `adb shell` (uid 2000, domain shell) ran `setprop persist.vendor.dbgserver 0` successfully, although the policy reserves that vendor property. Any app can set properties this way while permissive.
