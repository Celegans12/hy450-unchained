# Performance of our Android on the eMMC (from 2026-12-11)

User report (2026-12-11, after the eMMC install): "sometimes when pushing a button it takes a couple of seconds for
anything to change". Data in `device-audit/perf-20261211/`.

## Snapshot 2026-12-11 15:08 (7 min after boot, right after 7 Play updates)
- CPU 4x up to 1512 MHz (schedutil), most time at 1320-1512; cpuidle WFI + cpu-sleep-0 both used (TF-A 0033 works).
- **Temperature 83-85 C near idle** (trip points 95/105/115 C, no cooling device active yet). Earlier note: 77 C idle
  after the CPU-idle fix (2026-12-07); recheck with the lamp/fan state and room temperature.
- RAM 1.9 GB (CMA 256 MB reserved), status "moderate": ~740 MB available, 280 MB in zram swap; lmkd killed 19 cached
  apps (adj 905-985) in 7 min, none foreground; 61k major faults since boot.
- Top PSS: system_server 153 MB, tvlauncher 107 MB, Play Store 80 + 35 + 31 MB (3 processes), Katniss (Assistant)
  54 + 35 MB, GMS 51 + 45 MB, TTS 39 MB, mediashell (Cast) 33 MB.
- Apps compiled (speed-profile) incl. the launcher, SystemUI, Play Store, GMS, YouTube.

## Trace 1 (perfetto 70 s, simulated remote via `input keyevent`, 15:13) - `lag.pftrace`, `keys.sh`
- Tool: host trace_processor_shell built from ~/aosp17 (re/newos/226_build_trace_processor.sh).
- **Home screen is OK under injected keys:** key delivery 3-16 ms; launcher frames 50th 15 ms, 90th 29 ms, 99th 150 ms;
  worst launcher frame 321 ms. App starts: Play Store 0.6 s, YouTube 1.1 s of skipped frames. No multi-second stall.
- **VLC (org.videolan.vlc 3.7.2, installed 2026-12-07 for the decoder tests) used 39 s CPU in 70 s**: started by
  itself when the home screen was scrolled (its home-screen channel), then ~0.9 core for ~45 s on one thread
  (DefaultDispatch, media library) and stopped. Recurs whenever the launcher wakes it.
- **The colour-bar thumbnails on the home screen are our decoder test clips** (/data/local/tmp/clips, zc/clips:
  testsrc patterns) in VLC's home-screen row (content://android.media.tv/preview_program: vp9_1080p60,
  hevc_2160p30, ...). Not a display fault.
- **The remote is IR this boot**, not Bluetooth (input devices: sunxi-ir, gpio-keys, virtual-search). Injected keys
  skip the IR path, so trace 1 cannot show IR-side delay.

## Play Store search error (2026-12-11)
"Authentication is required" on search after the Play Store update to 49.2.23-31 (GMS 25.50.34); the account is
present; logcat: `Finsky: IllegalStateException: More than one auth provider provided result`. Open.

## Recorder for real-remote lag (running since 2026-12-11 15:17, ends at reboot)
`/data/local/tmp/lagrec.sh` -> /data/local/tmp/lag/: ir.txt (getevent -lt on sunxi-ir), logcat.txt (rotating 4x4 MB),
stats.txt every 10 s (temp, freqs, load, MemAvailable, PSI cpu/io, major faults, foreground activity).
Next: the user notes the time of a slow press; compare IR event time vs the app's reaction.

## VLC removed (2026-12-11 15:20, user OK)
`pm uninstall org.videolan.vlc`; its preview programs / channel / watch-next rows left the TV provider within 10 s.

## Trace 2: browsing session after VLC was removed (15:25, `browse.sh run2`, `browse.pftrace`, 14 screenshots)
User's point: up/down on Home does little; browse the tabs (Search, Home, Shop, Apps), open detail pages, apps,
YouTube video, Play Store. Per-press measurement `keylat2.sql` (key event -> end of the first DrawFrame of the
receiving app; longest main-thread slice within 3 s).
- Every press that changed the screen drew within 30-250 ms in the launcher; heaviest launcher frames 0.2-0.6 s
  (tab switch / row load, e.g. doFrame 596 ms); Play Store open 0.9 s (doFrame 807 ms); YouTube ~1 s.
- The apparent 1.7-5.9 s "hangs" in the table are no-op presses (right on the Shop banner, a third "up" on the tab
  bar): the key runs through ViewPostImeInputStage in ~0.2 ms with **no scheduleVsync** = no view took it. A handled
  key shows ViewPostImeInputStage of several ms + Choreographer#scheduleVsyncLocked. Use that test before calling a
  missing frame a hang.
- During those windows the CPU was mostly idle (2-3 core-seconds over 4 cores x 5-10 s), launcher threads not
  blocked (no D state), disk almost idle.
- **No multi-second freeze reproduced** with VLC gone. Prime suspect for the user's freezes so far: VLC's media
  scans (CPU + eMMC reads of the GB-sized test clips) whenever the launcher woke it.
- Side notes: the audio HAL (android.hardware.audio.service.rpi) takes ~5 % of a core while idle; YouTube (Cobalt)
  has no DrawFrame slices, so its key latency needs frametimeline instead.

## App opening and tab switching (2026-12-11 15:40-15:55, user: "start on app opening and tab switching")
Benchmark `device-audit/perf-20261211/bench.sh <label>`: cold + warm `am start -W` (Play Store, YouTube, Settings,
3 runs each) and Home/Shop/Apps tab switching x3 (gfxinfo framestats of the launcher).
| run | Play cold | YouTube cold | Settings cold | warm (all) | tabs: janky / p90 / p99 |
|---|---|---|---|---|---|
| base1 | 1388 / 959 / 855 | 1768 / 1209 / 1070 | 1148 / 788 / 703 | 179-307 | 12.3 % / 48 / 105 ms |
| cs1: background cpuset 0-1 + shares 256, system-background 0-2 + 512, restricted 0-1 | 1313 / 860 / 882 | 1017 / 1034 / 1134 | 662 / 735 / 869 | 159-268 | 10.3 % / 44 / 113 ms |
| speed1: cs1 + launcher, Play, YouTube, Settings compiled `speed` | 1186 / 1347 / 1529 | 1196 / 1293 / 1840 | 1023 / 766 / 923 | 144-293 | 10.2 % / 44 / 93 ms |
- The slow frames are CPU work at full clock: the main thread runs at 1502-1512 MHz (GPU 696 MHz, max) during every
  frame > 200 ms; RecyclerView layout / onCreateViewHolder (row inflation) dominates; up to 195 ms runnable per frame.
- cs1 = small gain (fewer late frames), within noise for app opens: only 44 threads are in `background`, 1256 in
  `foreground` (GMS and other bound services). Live only (gone at reboot); not yet in the sources.
- `speed` compilation: **cold opens slower** (bigger oat files to page in), warm/tab marginally better -> reverted to
  speed-profile (`cmd package compile -m speed-profile -f`).
- Cold-start trace (`cold.pftrace`, perfetto stdlib android_startups): YouTube cold 1403 ms = main thread Running
  611 ms, Sleeping (binder to system_server/GMS) 386, Runnable 264, D (disk) 81. Play Store 988 ms.
  **Return to the launcher ("hot" start on Home/Back) 359-388 ms every time**: performResume 110-160 ms (binder
  78 ms) + first traversal ~100 ms.
- Conclusion so far: no cheap system knob left (clock maxed, disk not the bottleneck); the remaining levers are less
  work (lighter launcher, fewer resident Google services), shorter animations (perceived), and contention
  (foreground vs top-app CPU weight).
- Trace config note: perfetto `write_into_file` needs `flush_period_ms` and a RING_BUFFER (trace_processor warns about
  DISCARD + no flush).

## Debloated home screen (2026-12-11 15:55-16:10, user: "I won't use Shop/movies/recommendations, mainly YouTube")
- Launcher = Android TV Home 7.8.9 (Play update). Its rows ("Top selling movies", "Recently Added"), the
  "Recommended For You" banner with trailers and the Shop tab are **server content fetched by the launcher itself**
  (uid 10044: 149 MiB received; GMS 0), cached in its Page.db; TvProvider channels: only "Play Next". No apps-only
  mode in this version; Home screen settings: video + audio previews (were on -> switched off), Customize channels.
- Steps: previews off; `cmd connectivity set-chain3-enabled true` + `set-package-networking-enabled false
  com.google.android.tvlauncher` (FIREWALL_CHAIN_OEM_DENY_3; **neither survives a reboot**, measured); `pm clear
  com.google.android.tvlauncher`, then select the existing account on its "primary account" screen. Result: tabs
  Search / Home / Apps, Home = Favorite Apps + a "Customize your Home screen" card. Stays clean even with the
  launcher's network back on (60 s + restart) - the reset state has no services chosen; the block is the safety net.
- Measured (bench `debloat1`, cs1 cpusets still live):
  | | base1 | debloat1 |
  |---|---|---|
  | launcher PSS | 107 MB | 71-73 MB |
  | return to Home (am start -W HOME, hot) | 359-388 ms (trace) | 100-171 ms |
  | tab switching janky / p50 / p90 / p99 | 12.3 % / 25 / 48 / 105 ms | 4.0 % / 14 / 25 / 57 ms (3 tabs now) |
  | Play / YouTube / Settings cold | 855-1388 / 1070-1768 / 703-1148 | 800-941 / 969-1139 / 697-825 |
  | warm opens | 179-307 ms | 152-224 ms |
- Made permanent in init.hy450.rc (with the cpusets) for the next build; until then re-apply after a reboot.

## Whole-ROM debloat inventory (2026-12-11 16:20, 18 min after a reboot; device-audit/perf-20261211/inventory.txt, runtime.txt)
98 system packages + YouTube (user). Running and costing (PSS / CPU since boot):
- Google Assistant / voice search `com.google.android.katniss` (interactor 53 MB + search 33 MB, 5 s CPU): the
  remote is IR (no microphone); also provides the Search tab. + `com.google.android.tts` 15 MB.
- Chromecast built-in `com.google.android.apps.mediashell` 32 MB, 6 s CPU.
- `com.google.android.tv.remote.service` (phone remote app) 14 MB; `com.google.android.tv.dfuservice` (firmware
  updater for Google BT remotes); `com.google.android.tungsten.setupwraith` (TV Setup, still running) 13 MB.
- Bluetooth 27 MB (kept for the planned BT remote / audio).
- Native: cameraserver 9 MB (no camera), audio HAL ~5 % of a core while idle (measured in trace 2), Widevine (keep).
- Needed: system_server 159 MB, SystemUI 53, GMS 49 + 45 + 39, Play Store 42 + 25, launcher 59, YouTube.
- Not running, storage only (no runtime gain): cts shims, dynsystem, htmlviewer, healthconnect, photopicker,
  managedprovisioning, feedbackconsent, dreams.basic, settings.intelligence, calendar/contacts providers.
Network history before the reboot: launcher 149 MiB (now blocked), Play Store 120 MiB.
**Switched off 2026-12-11 ~17:05 (user), `pm disable-user --user 0`, undo with `pm enable <pkg>`:**
com.google.android.katniss (Assistant / voice search), com.google.android.tts, com.google.android.tv.dfuservice
(Google BT-remote updater), com.google.android.tv.remote.service (phone remote). No crash afterwards; the launcher
keeps a Search tab with a plain mic icon (dead without Katniss). MemAvailable +15 MB at once (more as caches settle).
Kept by the user's choice: TV Setup, Chromecast built-in. These are user-data states (survive reboots, not in the build).
**Switched off 2026-12-11 ~17:20 (user: "3-4-5"):** com.android.adservices.api, com.android.ondevicepersonalization
.services, com.android.federatedcompute.services, com.android.statementservice (pm disable-user; no crash). The
leftover `.adservices` process belongs to android.ext.services (uid 10070, core: notifications/autofill) -> kept.
Build: no camera service (P5), GApps without Katniss/TTS/DfuService/AtvRemoteService (P6) - own-os-next-build.md.
**Audio HAL idle CPU: not a problem** - 0 ticks in 30 s with nothing playing (AudioFlinger output in standby). The
~5 % in traces 1/2 was the launcher's audio previews playing trailer sound (previews now off).
