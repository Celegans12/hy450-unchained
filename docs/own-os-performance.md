# Own Android 17 vs stock: performance and specs

Measured 2026-12-06 over ADB/Wi-Fi on our Android 17 (kernel 6.18.38, tree fc9dfc99), running from the USB stick
with kernel/DTB/ramdisk loaded over FEL. Stock numbers come from `device-audit/ota-bench-before.txt` (2026-12-01,
stock Android 11 / kernel 5.4, before init_on_free) and `device-audit/perf-baseline-july.txt`. Same commands on
both where possible (toybox `dd | sha256sum`, `mods/kernel/tools/memchurn.c`). Script: `device-audit/own-android-bench.sh` (output own-android-bench-20261206.txt);
rerun it on stock for the missing cells.

## Specs

| | Stock (Android 11, 5.4, 32-bit userspace) | Ours now (Android 17, 6.18, 64-bit) |
|---|---|---|
| CPU max | 1512 MHz @ 1.10 V | **1296 MHz** (HY310 OPP table in the mainline DTB) |
| CPU governor | schedutil | schedutil |
| CPU thermal | throttling starts at **105 C** (80 C trip has nothing bound) | passive trips **75 / 85 C** - throttles almost all the time (board idles at ~70 C) |
| GPU | Mali-G31, blob r20p0, **fixed 700 MHz** | Mali-G31 with Panfrost + Mesa 26.3.1, devfreq 150-**600 MHz** (sits at 200) |
| RAM total | 2000 MB (CMA 24 MB) | 1946 MB (CMA 128 MB: AFBD scanout) |
| zram | 1.5 GB lzo-rle | **none** (configured, never switched on) |
| Storage | eMMC | USB stick, ~25 MB/s read (`dd` 256 MB from the system partition: 10.1 s) |
| Composition | vendor HWC 2.2 | drm_hwcomposer client backend (GPU composes everything) |

## Benchmarks

| Test | Stock | Ours | Note |
|---|---|---|---|
| sha256 of 256 MB, 1 core | 1.23 / 1.25 / 1.25 s | 1.20 / 1.21 / 1.27 s | Equal although ours ran at <= 1296 MHz vs 1512 (64-bit userspace makes up the clock gap) |
| 4 x sha256 256 MB in parallel | - | 2.09 / 2.15 s | |
| memchurn 64 MB x 40 | 458-464 MB/s | **548-592 MB/s** (+20-27 %) | |
| `dd` 2 GB zero -> null | - | 1.16 s | |
| TV Settings cold start (warm runs) | - | 1115 ms; 940 ms after a full AOT compile; 893 ms + performance governor | Stock to measure (same app exists) |
| Boot: boot_progress_enable_screen | 21.6 s | 117 s | Not comparable yet: first boot (dexopt), 5 s debug pause in preinit, USB stick at 25 MB/s, 45 s FEL wait not counted |

## UI frame timing (TV Settings, 30 DPAD presses, `dumpsys gfxinfo`)

| Setup | Janky | p50 | p90 | p99 | GPU p50 |
|---|---|---|---|---|---|
| As built (apps "verify" only, schedutil, thermal-capped) | 12.8 % | 19 ms | 34 ms | 85 ms | 4 ms |
| + full AOT compile of Settings/SystemUI/launcher | 10.8 % | 18 ms | 34 ms | 69 ms | 4 ms |
| + performance governor (still capped to 1104-1200 MHz by the 75 C trip) | 8.6 % | 17 ms | 27 ms | 57 ms | 4 ms |

The GPU is not the limit (4 ms per frame); the delays are CPU-side (slow UI thread, slow issue of draw commands).

## RAM (idle, 21 min after boot, launcher + Settings)

- `dumpsys meminfo`: Used 1097 MB (773 MB PSS + 324 MB kernel), Free 880 MB, status **moderate** (no zram).
- Biggest: system_server 165 MB, surfaceflinger 92 MB (GPU composition buffers), SystemUI 68 MB, zygote64 41 MB.
- Stock at 2 min: MemAvailable 1357 MB with 1.5 GB zram, but ~25 vendor/Google processes (mphotool cast/DLNA/AirPlay,
  toofifi, GMS, katniss); none of those run on ours.

## What to change for the full build (ranked by effect)

1. **Thermal trips like stock** (control from 105 C, critical 115 C) instead of 75/85 C - removes the constant CPU cap.
2. **CPU OPPs of our unit**: 1416 MHz @ 1.06 V and 1512 MHz @ 1.10 V (measured on stock; the mainline cap at 1296
   came from the HY310, where 1416 corrupted memory). Validate with a long memory test before keeping 1512.
3. **GPU 700 MHz** OPP for our bin (0x000a0040).
4. **AOT-compile apps** (PRODUCT_DEX_PREOPT_DEFAULT_COMPILER_FILTER / system server filter speed-profile).
5. **zram on** (`swapon_all /vendor/etc/fstab.hy450`).
6. Internal eMMC instead of the USB stick, drop the 5 s preinit pause -> boot time comparable with stock.

To finish the comparison: run the same benchmark on stock once (Settings cold start, gfxinfo scroll in its Settings).

## Stock vs build 1, same tests (2026-12-07)
Stock: Android 11 July 2025 firmware on the eMMC, measured over USB ADB 07:20-07:35 device time, screen on and awake.
Build 1: our Android 17 (Mali image, kernel fbe0a05a, CPU cap 1320, from the USB stick), 13:15-14:12.
Tools: re/newos Settings DPAD benchmark (bench.sh/b2.sh), mods/android-hy450/tools/codecbench (NDK AMediaCodec into
an AImageReader surface; 64-bit for ours, 32-bit `codecbench32` for stock, whose userspace is 32-bit only), 10 s
test clips (testsrc2 + noise, ffmpeg 8.1.1) in the scratchpad.

| Test | Stock | Build 1 | Note |
|---|---|---|---|
| Idle CPU busy (screen on, 15 s) | 12.7 % (sugov 22 %, stk_acc_int accel IRQ kworker 12 %) | ~9-10 % (sugov 8.6 %, SF vsync thread 5 %) | |
| Idle temperature | **74.5 °C** | 80-83 °C | stock has CPU idle + lower voltage per OPP (I6) |
| Settings warm start | 957-1112 ms (phone-style com.android.settings) | 706-794 ms (TV Settings) | different apps |
| Settings scroll frame times | p50 10-11 ms, p99 34-61 ms (Android 11 "janky" 24-27 %, not comparable) | p50 16-19 ms, p99 105-200 ms, janky 7.9-10.7 % | different apps; our tail is long |
| YouTube cold / warm start | **1405 ms** / - | 4884 / 297 ms | stick I/O (I3) |
| Play Store cold / hot | **1192** / 239 ms | 3434 / 486 ms | stick I/O |
| I/O pressure during starts | ~1.5 % some | 55 % some, 30 % full | stick: 13 MB/s, eMMC HS400 146 MB/s |
| YouTube 1080p VP9 playback | decoder process 12 %, YouTube 45 %, SF 30 %; **79 °C** | c2 service 56 %, YouTube 53 %, SF 19 %; **93 °C** | our NV12->YV12 copy + GPU composition (I1) |

**Decoders (max fps / real-time total CPU of 4 cores / decoder process % of one core):**

| Clip | Stock (Allwinner OMX, hardware) | Build 1 (c2.ffmpeg via v4l2-request: cedrus) |
|---|---|---|
| H.264 1080p30 | 114.5 / 22 % / 16 % | 49.5 / 35 % / 63 % |
| H.264 1080p60 | 129.4 / 25 % / 18 % | **49.9 / 45 % / 96 %, cannot keep up (600/600 late)** |
| HEVC 1080p30 | 256 / 19 % / 14 % | not run (hang before) |
| HEVC Main10 1080p30 | **213.9, paced 29.8 fps 4 late, 74-76 °C** | fast 45.2; **paced run: silent hard hang ~4 s in (89 °C)** |
| HEVC 2160p30 | 67.2 / 22 % / 16 % | not run |
| VP9 1080p30 / 60 | 150.9 / 22 % ; 173.8 / 27 % | not run (YouTube VP9: see above) |
| AV1 1080p30 | 124.2 / 21 % / 23 % (OMX av1) | no decoder in build 1 (AV1 is build 2) |
| VP8 1080p30 | 111.1 / 21 % | not run |
| MPEG-4 1080p30 | 112.6 / 20 % | not run |
| MPEG-2 1080p30 (.mpg) | no decoder found for the track | not run |

Reading: the VE hardware is 2-5x faster than what our path delivers, at a fraction of the CPU. Our bottleneck is the
copy out of the decoder buffer (patch 0042 in build 2b) and the YV12 output that cannot be scanned out (GPU
composition). Stock hands decoder buffers to the display directly. Zero-copy output into scan-out-capable buffers
(NV12 in CMA, device composition) is the big next item. HEVC 10-bit: the hardware handles it on stock, so the hang
is in our cedrus/v4l2 path or thermal; retest on 2b cool, alone, with the bootlog running.


## Build 2d vs stock, video decode (2026-12-08) [C]
Same clips and tool on both (codecbench fast, frames/s). Ours: build 2d (frames in flight, zero-copy, 1080p scale-down
for >1080p, CPU 1512, CPU idle on), first boot. Details: video-decoding.md.

| Clip | Stock | Build 1 | Build 2d |
|---|---|---|---|
| H.264 1080p (same clip) | 126 | - | **125.8** |
| VP9 1080p60 | 173.8 | 68 (2c: 113) | **173.1** (182 in the live test) |
| HEVC 1080p30 | 256 (other clip) | - | 202.6 |
| HEVC 2160p (same clip) | 66.9 (outputs 1080p) | 24 | 45.9 (outputs 1080p) |
| AV1 1080p30 | 124 | none | **192.9** |
| VP8 1080p30 | 111.1 | - | 106.7 |
| HEVC 4096x2160 (DCI) | - | configure failed | 42.5 |
| H.264 4096x2160 (DCI) | - | configure failed | 22.0 (not real time) |
| YouTube 1080p codec CPU | 12 % | 56 % | **9.3 %** |

## Installed system vs stock (2026-12-11 17:31, eMMC, build 2e + the 2026-12-11 tuning) [C]
Fresh reboot, next-build settings applied by hand (background cpusets, launcher offline), debloated (performance.md).
Script `device-audit/perf-20261211/final_bench.sh`, output `final_bench.txt`. Stock values from the sections above.

| Test | Stock | Ours | |
|---|---|---|---|
| Boot: boot_progress_enable_screen | **21.6 s** | 33.9 s (2e); **22.0 s (build 3, 2026-12-12, prefetch replay)** | level with stock since build 3 (prefetch P16 + preload list P24; 26.6 s on the recording boot) |
| MemAvailable after boot | **1357 MB** (2 min, 1.5 GB zram, CMA 24 MB) | 981 MB (1.5 min, CMA 256 MB for display) | |
| Idle CPU busy, home screen | 12.7 % | **2.8 %** | |
| Idle temperature | **74.5 °C** | 77 °C | |
| sha256 256 MB, 1 core | 1.23-1.25 s | **0.92-0.98 s** | +25-33 % |
| 4 x sha256 256 MB | - | 1.88-1.89 s | |
| eMMC read 256 MB | ~146 MB/s (HS400 figure) | 135-138 MB/s | |
| YouTube cold (runs 2-3) | 1405 ms | **1037-1077 ms** (first after reboot 2069) | |
| Play Store cold / warm | 1192 / 239 ms | **819-925 / 164-201 ms** | |
| TV Settings cold / warm | (phone Settings 957-1112 warm) | 634-660 / 202-225 ms | different apps |
| Return to home (hot) | - | 123-179 ms | |
| TV Settings 30 DPAD, gfxinfo | (phone Settings, not comparable) | janky 8.0 %, p50 19, p90 40, p99 113 ms, GPU p50 8 ms | |
| HDMI input latency | 408-423 ms | **276-281 ms** (direct path, hdmi-latency.md) | |
| YouTube 1080p decoder CPU | 12 % | **9.3 %** (build 2d) | |

Decoders (codecbench fast, fps; temperature after each run in brackets):
| Clip | Stock | Ours |
|---|---|---|
| H.264 1080p (same clip) | 126 | 119.5 (86 °C) |
| H.264 1080p30 / 1080p60 | 114.5 / 129.4 | 113.0 / 129.0 |
| VP9 1080p60 | 173.8 | **185.0** (93 °C) |
| HEVC 1080p30 | **256** | 212.3 |
| HEVC 2160p (same clip, 1080p out) | **66.9** | 49.1 |
| AV1 1080p30 | 124.2 | **220.3** |
| VP8 1080p30 | **111.1** | 105.1 |
| MPEG-4 1080p30 | **112.6** | 92.8 (95 °C) |
Charts: hy450-open/assets/bench-video-decode.svg, bench-app-start.svg (README).

## Build 3 installed vs stock (2026-12-12 13:55, eMMC, build 3d) [C]
Same script as the 2e run (`device-audit/perf-20261212/final_bench.sh`, output `final_bench.txt`), fresh boot, as root.
Run 1 (`final_bench_run1_uncompiled.txt`) came straight after the update: TV Settings had lost its compiled code (its
system copy changed in build 3) and scrolled worse (janky 12.2 %); `cmd package bg-dexopt-job` (what Android does on
its own when idle) put it back to speed-profile, then reboot and run 2 below. Decoders: run again with a cool-down to
80 C before each clip, two runs each (`decoders_cool.txt`); the back-to-back figures at 88-95 C are 5-10 % lower.

| Test | Stock | 2e (2026-12-11) | **Build 3** |
|---|---|---|---|
| Boot: boot_progress_enable_screen | **21.6 s** | 33.9 s | **21.9-22.4 s** (prefetch replay; 26.6 s on the recording boot) |
| MemAvailable after boot | 1357 MB (2 min) | 981 MB (89 s) | 862-866 MB (53 s, i.e. 36 s earlier); 930 MB at the end of the run |
| Idle CPU busy, home screen | 12.7 % | 2.8 % | 3.9-4.0 % (measured 2 min after boot, 36 s earlier than 2e) |
| Idle temperature | 74.5 C | 77 C | 79-81 C (room / lamp; same thermal setup) |
| sha256 256 MB, 1 core | 1.23-1.25 s | 0.92-0.98 s | 0.90-0.94 s |
| 4 x sha256 256 MB | - | 1.88-1.89 s | 1.80-1.93 s |
| eMMC read 256 MB | ~146 MB/s | 135-138 MB/s | 119-141 MB/s (1.81 / 2.15 s) |
| YouTube cold (runs 2-3) / warm | 1405 ms | 1037-1077 / - | **983-999** / 210-236 ms (first after reboot 2699) |
| Play Store cold (runs 2-3) / warm | 1192 / 239 ms | 819-925 / 164-201 | **812-879 / 176-186 ms** |
| TV Settings cold (runs 2-3) / warm | - | 634-660 / 202-225 | 682-697 / 167-198 ms |
| Return to home (hot) | - | 123-179 ms | 156-235 ms |
| TV Settings 30 DPAD (gfxinfo) | - | janky 8.0 %, p90 40, p99 113 | janky 8.4-10.7 %, p90 40-46, p99 105-150 (4 runs; settled runs 8.4-9.7 / 40-46 / 105-113); device composition in front mode |

Decoders, codecbench fast, fps (build 3: mean of two runs started at <= 80 C; range in brackets):
| Clip | Stock | 2e | **Build 3** |
|---|---|---|---|
| H.264 1080p (same clip) | 126 | 119.5 | **165.1** (164.8-165.3) |
| H.264 1080p30 / 1080p60 | 114.5 / 129.4 | 113.0 / 129.0 | **145.9** (142.3-149.5) / **158.9-162.6** (hot) |
| VP9 1080p60 | 173.8 | 185.0 | **201.0** (200.8-201.1) |
| HEVC 1080p30 | 256 | 212.3 | **284.3** (280.0-288.5, AFBC) |
| HEVC 2160p (same clip, 1080p out) | 66.9 | 49.1 | **70.2** (69.9-70.5) |
| AV1 1080p30 | 124.2 | 220.3 | **207.4** (195.1-219.7) |
| VP8 1080p30 | 111.1 | 105.1 | **140.4** (138.8-142.0) |
| MPEG-4 1080p30 | 112.6 | 92.8 (software) | **153.7** (149.2-158.1, hardware) |

Build 3 beats stock on every decoder and on YouTube / Play starts, and is level on boot time. Behind stock: free memory
after boot (256 MB CMA for the display, Google services) and idle temperature.
