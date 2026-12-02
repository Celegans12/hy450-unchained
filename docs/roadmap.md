# Roadmap after v3 (research 2026-12-02)

Four parallel research passes (software updates, apps, unused hardware features, community news).
Raw reports: agent hand-backs summarised here; helper scripts in `re/features/`, `re/guard2/`, `re/selinux/`.
Ranking = value for the user vs risk vs effort. [C] confirmed in code/data, [S] external source (dated), [I] inferred.

## Tier 1 — do next (high value, low risk, small)
1. **Fix the second /oem writer (bug from oem_ro) - now two files + an oops risk, see vendor-driver-source.md item 5** — the kernel saves accelerometer calibration to
   `/oem/sensor_calib` / `/oem/gsensor_data` during the vendor "init angle" step [C strings]. With /oem
   read-only that save fails (like the volume did). Fix: bind-mount writable copies from /data/vendor/hy450,
   same as audio_config.ini.
2. **Kernel attack-surface module** [I, updates research]: block `io_uring_setup` (nothing on Android 11 uses
   it; many 5.4 bugs), unregister/guard the USB webcam (uvcvideo) and USB-audio drivers that were used in
   physical exploit chains (CVE-2024-53104/53197/53150); keep HID. Pointer/registration level, reversible.
3. **Guard: fan + temperature panel and fan-error alert** — show fan RPM (`/sys/class/prj/info`), CPU/GPU temps;
   listen for `com.htc.fanError` (PhoneWindowManager sends it on `FAN_STATE=RPM_ERR`; its only receiver,
   closedialog, is disabled, so no warning ever appears today) [C]. Warn early when RPM drops.
4. **Guard: more picture controls** (tvserver PQ types, [C] PQType.java): gamma (11), DCI (9), black
   extension (10), noise reduction (7/8), HDMI PC/game mode (20), RGB range (codes 113/114), HDMI signal info
   (149), test pattern for focusing (15/16).
5. **Guard: audio modes** via audio HAL keys [C]: `audio_mode` (standard/music/movie/news/user), 7-band EQ,
   auto volume / night mode (`avc_*`), DRC, surround, balance. Saved in the already bind-mounted audio_config.ini.
6. **Apps** (all armeabi-v7a checked, [S] 2026):
   - SmartTube **F-Droid build** (`app.smarttube.fdroid`, F-Droid-signed; avoids the 2025 key-theft incident);
     keep YouTube for Google TV disabled as fallback.
   - Open-source AirPlay receiver to replace the vendor casting: jqssun **AirPlay Server** (PIN auth) or
     **CastBay** (AirPlay + DLNA; keep telemetry off). No open Miracast sink exists; Chromecast built-in impossible.
   - **Material Files** (file manager; the device has none), phone-side Bluetooth remote apps (jqssun/Atharok).
   - Optional: Jellyfin (0.20.1, Android 6+), Kodi 21.3, Projectivy (HDMI tiles, closed) or LTvLauncher (open).
   - Ad-block: Private DNS (`settings put global private_dns_mode hostname` + specifier) stacks with our hosts
     file. AdAway rewrites hosts — only if our blocklist moves into its lists first.

## Tier 2 — worth doing, more work or a decision
7. **SELinux enforcing** (staged plan in `re/selinux/REPORT.md`) — the single biggest security gain
   (closes app→property/ctl.* and most app→kernel paths). Needs a feature-exercise session with the user.
8. **Guard: one-shot "Level picture"** (pitch + roll from the STK8BA53 `xyz_data`, averaged; port the vendor
   pitch model + roll rotation; apply via SF 1050; keep vendor auto-keystone off) [C design].
9. **Guard: HDMI-CEC toggles + "standby connected devices on shutdown"** (tvserver 74) — first check
   `dumpsys hdmi_control` to see if CEC is wired.
10. **USB audio output** — uncomment the vendor audio-policy include via module overlay (driver + HAL present).
11. **Bluetooth (security)** — patch level 2022-02 is open to CVE-2023-45866 (BT HID keystroke injection) while
    BT is on; the remote needs BT. Options: accept, or rebuild AOSP-11 Bluetooth from the last android-11
    security tag into our OTA (medium effort).
12. **Hidden vendor menus** via bind-mounted `/oem/shortcuts.config`: boot source + audio mode (safe). Keep
    power mode (env write), RGB sliders (Reserve0 writes), device mode hidden.

## Tier 3 — possible, high effort or risk
13. Rebuild AOSP-11 security libraries (libwebp/skia, media, freetype, conscrypt) into our OTA.
14. Text-patch module for CVE-2025-38352 (posix-cpu-timers, exploited in the wild, hits 32-bit ARM; 1-line fix
    but needs a code trampoline → panic risk).
15. Scheduled power-on (RTC wakealarm; AR100 watches RTC, untested) / power-on with mains (env `BOOTMODE`
    via OTA env.fex only).
16. White balance via `factorySetWBValueNotSave` (test semantics first), PIP (needs low_ram=false).
17. Bluetooth-speaker mode — vendor feature complete but **turns Wi-Fi off** (cuts ADB); only with a Guard
    re-implementation that keeps Wi-Fi.
18. tzdata / root-CA refresh (small value).

## Not worth it / not possible (decided)
- Google Play system updates: ended for Android 11 in Q4 2025 [S source.android.com]; our APEXes are
  AOSP-signed, so Google's would not apply anyway [C].
- GSI / Android 12–16: other H713 units reach only a blank screen (vendor HWC); projector framework lost.
  lineage-on-magcubic targets sun50iw15p1 (L018), not ours [S, 2026-12-01].
- ~~Mainline Linux: our board (h716m/HY450) unsupported; loses Android apps/DRM.~~ Overtaken 2026-12-02: we wrote our own HY450 board profile and run Android 17 on top of mainline 6.18 (own-os.md).
- Dynamic GPU clock, new AIC8800 firmware/driver (measured 2026-12-02), MEMC (absent), LED dimming
  (hardware), wake-on-LAN (no Ethernet), status LEDs (no DT node).

## Community news 2026-11-15 → 12-02 [S]
No newer H713 firmware (newest still 2025-09-22). New: lineage-on-magcubic (L018/H726 class), Bakanor
GSI analysis (not installed), carlosbrito92 keystone/projection RE (matches ours: 1050, SetMirrorMode),
caglarsayin HY300 Pro+ toolkit (ADB 5555 forced), H726 BADBOX removal repos (IoCs already covered here;
TCP 1234 console not present on our build). well0nez mainline: still no HY450.
