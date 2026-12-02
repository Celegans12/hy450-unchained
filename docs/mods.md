# Installed mods

Everything here is platform-signed with the **public AOSP test key** (`mods/keys/platform.pk8`/`.x509.pem`, fetched from AOSP android11-release). That gives the mods system rights without root or flashing. Sources and build scripts are in `mods/`. Build with WSL: `bash mods/<mod>/build.sh` (needs `aapt apksigner zipalign dalvik-exchange openjdk-17-jdk-headless android-sdk-platform-23`).

## HY450 Guard: `org.hy450.guard` (installed 2026-11-30) [C]
- Runs as **system uid 1000** (`sharedUserId=android.uid.system`). This proved the test-key route works.
- **What it does at boot, on "Apply" and on package add/replace/change:**
  - Keeps these disabled: `com.htc.storeos`, `com.htc.htcotaupdate`, `android.rockchip.update.service`, `com.htc.expandsdk`, `com.htc.eventuploadservice`, `com.htc.closedialog`, `com.hy.storeos`, `com.hy.hyotaupdate`, and anything starting with `com.hotack.`.
  - Sets `/dev/block/mmcblk0` from 0666 to **0660** (switch, default ON).
  - Can stop the `qw` root daemon via `ctl.stop` (switch, default **OFF**; untested).
- **Verified:**
  - It disabled the 2nd updater.
  - mmcblk0 went 666→660 and is reapplied after reboot.
  - Re-enabling storeos by hand gets **auto-re-disabled within about 2 s** (PACKAGE_CHANGED).
- **UI:** the "HY450 Guard" launcher entry (leanback + normal), or `am start -n org.hy450.guard/.MainActivity`. Logs: `logcat -s HY450Guard`.
- **Undo:**
  1. `adb uninstall org.hy450.guard`
  2. Re-enable any package with `pm enable <pkg>`.
  3. Reboot; mmcblk0 returns to 0666 via ueventd.

## WebView provider overlay: `org.hy450.overlay.webview` (installed 2026-11-30) [C]
- A runtime resource overlay on `android`. It replaces `xml/config_webview_packages`, allowing **`com.google.android.webview`** (only if signed with Google cert SHA-1 `38:91:8A:45…57:88`, taken from the device's Play Services) **plus** the stock `com.android.webview` as fallback.
- **Accepted from /data without flashing:** `cmd overlay lookup` resolves the resource to our overlay (survives reboot).
- **But it does NOT take effect [C] (2026-11-30).** WebViewUpdateService reads the list via `Resources.getSystem()`, which only contains firmware-baked (static/preinstalled) overlays. After installing Google WebView and rebooting, `dumpsys webviewupdate` still lists only `com.android.webview`. **Dead end without flashing.** It still works if baked into the firmware (`/product/overlay`).
- v1.1 trusts Google's dedicated **WebView signing key** `CN=webview, O=Google Inc.`, SHA-1 `1F:38:7C:B2…37:DD:45`. Note: this is *not* the Play Services key `38:91:8A…`. Cross-checked via Softpedia/AAPKS listings and APKMirror's key-continuity tag.
- **Installed but unused:** Google WebView 158.0.8127.93 (`com.google.android.webview`, from APKMirror, v3 signature verified, file SHA-256 in `downloads/`).
- **Working no-flash alternative:** the built-in `com.android.webview` is signed with the public AOSP **testkey** (`a40da80a…`). A newer WebView build with that package name, re-signed with the testkey, installs as a normal update. Undo: `pm uninstall-system-updates com.android.webview`. Candidates:
  - (a) Official Chromium snapshot `SystemWebView.apk` (storage.googleapis.com/chromium-browser-snapshots/Android/<rev>/chrome-android.zip; rev 1757938 on 2026-11-30). It is a dev build and likely lacks proprietary codecs.
  - (b) Repackage the verified Google 158 stable as `com.android.webview`.
- **Undo:** `cmd overlay disable org.hy450.overlay.webview` or `adb uninstall org.hy450.overlay.webview`, then reboot.

## WebView 158 as an update of the built-in engine (installed 2026-11-30) [C]
- Google's stable **Android System WebView 158.0.8127.93**, renamed from `com.google.android.webview` to **`com.android.webview`** and re-signed with the public AOSP **testkey** (the same key as the stock 83 engine), so it installs as an ordinary *update* of the system WebView. No flashing.
  - Source: APKMirror. The original's v3 signature was verified as Google's WebView key `1F:38:7C:B2…` before repacking.
- **Tooling:** `mods/webview-repack/repack.py` rewrites the binary manifest string pool (7 strings) **and** the fixed-width package-name field in `resources.arsc`. The first attempt without the arsc patch crashed every WebView app with "Package not found: com.android.webview" and was reverted within minutes. Then `zipalign -p` and `apksigner` with `mods/keys/testkey.*`. Build: `bash mods/webview-repack/build.sh` (input path is hardcoded; change it for new versions).
- **Verified:**
  - `dumpsys webviewupdate` shows the current provider is `com.android.webview 158.0.8127.93` (armeabi-v7a).
  - The WebView shell renders https://www.whatismybrowser.com with no crashes. Screenshot: `device-audit/webview158-test.png`.
- **Doesn't auto-update.** To update: download the new stable `com.google.android.webview` (armeabi-v7a or arm64+armeabi-v7a, Android 10+), verify the Google WebView key, re-run the build, `adb install -r`.
- **Undo:** `pm uninstall-system-updates com.android.webview` (back to 83.0.4103.120).
- The Google-named copy was uninstalled again. The overlay (`org.hy450.overlay.webview`) is still installed but inactive. It's kept for the future firmware build.

## HY450 Hardening Magisk module v1.0 (built 2026-11-30, NOT installed) [C]
- Source and build in `mods/hardening-module/` (`build.sh` → `HY450-Hardening-v1.0.zip`). Systemless; uninstalling the module in Magisk undoes everything.
- **What it does:**
  - `system/bin/wifi` → non-setuid stub (exit 1): kills the disguised setuid-root su.
  - `system/bin/qw` → stub (exit 0), plus `setprop ctl.stop qw` in post-fs-data/service: kills the vendor superuser daemon.
  - `post-fs-data.sh`: `chmod 0660 /dev/block/mmcblk0`, early. Guard does it too, later.
  - `system/etc/hosts`: blocks aodintech, triplesai, hanychx, the myqcloud OTA host, bigbigcloud, ipdatacloud, visionular and the baidu telemetry hosts. **Not** server.mphotool.com, because casting licence activation needs it.
  - `.replace` hides `/product/app/{StoreOs_QZ,HtcOtaUpdate_QZ,UpdateService_L010,ExpandSDK,EventUploadService}`.
  - **`system/etc/security/otacerts.zip` → OUR key only.** From then on, update_engine accepts only OTAs signed by us.
- `service.sh` logs the state: `logcat -s HY450Hardening`.

## Our OTA signing key (generated 2026-11-30) [C]
- `mods/keys/hy450-ota.pk8` (PRIVATE, RSA 4096) + `hy450-ota.x509.pem`. Cert SHA-256 `8A:4F:62:25:B7:CA:4D:6B:ED:0A:45:08:F0:1E:90:2E:5E:CB:B6:1A:9C:4C:CD:E9:09:68:FF:3C:1C:80:1F:00`.
- **Back it up; keep it secret.** Losing it means you can't push OTAs while the module is active. Fix that by disabling the module, which brings back the testkey, or by reinstalling a module with a new key.
- `gen_payload.py` now sizes signatures from the key (256 B testkey / 512 B ours).
- **After the module is active, sign every OTA (including the v0 rollback) with `--key mods/keys/hy450-ota.pk8`.**
- **Module v1.1 installed and verified 2026-11-30 17:17:** 18 hosts entries (adds ota-api, pb-api, faq and www.aodintech.com). `ota-api.aodintech.com` and `ota.triplesai.com` → 127.0.0.1. wifi stub, qw stopped, mmcblk0 660, otacerts = ours, 0 of the 5 vendor packages present.
- **RSA-4096 note (2026-12-01):**
  - AOSP `paycheck.py` hardcodes 256-byte signatures. I patched our copy (`update_payload/checker.py` line 519 → `not in (256, 512)`).
  - The device's update_engine strings show size-generic verification (`RSA_size`, `PadRSASHA256Hash(…, sig_hash_data.size())`), so 4096 should be accepted [I]. **Not yet proven on-device.**
  - Fallback if a 4096-signed OTA is ever rejected: disable the module in the Magisk app (testkey otacerts return), install a testkey-signed OTA, re-enable.
  - v0 rollback (Feb system + July bootloader, our key) verified: our key OK, testkey rejected. Path: WSL `~/ota-work/ota-v0/update.zip`.
- **Module v1.2 installed 2026-12-01 via ADB root** (`su -c magisk --install-module`; ADB root granted in Magisk Superuser → Shell). Verified after a cold boot:
  - **Accelerometer IRQ fix:** service.sh sets STK8BA53 reg 0x20 = 0 (INT1 active-low), keeps 0x17 = 0x10, and re-asserts every 60 s. Log: "0x20 was 0x1". **IRQ 759 → 31/s, idle CPU busy 13% → 9%**, keystone tilt `xyz_data` live.
  - **Firewall:** iptables + ip6tables `INPUT tcp dport 14035 DROP` (AOSP stub sound-trigger console). Re-asserted every 60 s.
  - **Perms:** `/sys/class/prj/*`, `prj343x/{sensor_*,xyz_data}` and stk83xx writable nodes → `0660 system:system` (were 0777/0666). There are no permission errors from vendor apps in logcat.
  - The fan still runs (75% / 2445 RPM). All earlier protections are intact.
  - **To verify by the user:** auto/manual keystone, focus, the power-button menu.
