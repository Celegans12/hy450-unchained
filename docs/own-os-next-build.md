# Own Android 17: list for the next build

Collected 2026-12-06 from the first working runs (picture, Wi-Fi, ADB over Wi-Fi). Evidence in log.md 2026-12-06 and
[own-os-performance.md](own-os-performance.md). Tick items off here when they are built AND verified on the device.

## Checklist for the next build (set 2026-12-06 13:00; every item goes in unless the user drops it)

Two images from the same sources: **Panfrost** (aosp_hy450_tv) and **Mali** (aosp_hy450_tv_mali, out/.../hy450m).

| # | Item | State |
|---|---|---|
| 1 | Widevine L3: `PRODUCT_HIDL_ENABLED := true` + hwservicemanager (device.mk) | fixed in source, hand test today |
| 2 | Standby defaults survive the Google setup (hy450_defaults.sh waits + reads back) | fixed in source |
| 3 | Mali image: kbase g29p1 rebuilt for the current kernel tree (176 picks the newest tree), images from out/.../hy450m (re/newos/181_next_build_both.sh; 175 takes P=...hy450m) | ready |
| 4 | CPU idle: android.config + 149 (CPU_IDLE, GOV_MENU, ARM_PSCI_CPUIDLE, CPU_IDLE_THERMAL), board DTS idle-states/cpu-sleep-0 on all 4 cpus (DTB compiles), 0900 regenerated; `cpuidle.off=1` escape hatch | ready |
| 5 | Focus app HY450Focus (accessibility key filter F4/F5 -> motor_ctrl cmd 8/9, 6 steps per press, 12 per repeat; ueventd motor_ctrl 0666; enabled by hy450_defaults.sh) | ready, tested live (uinput F4/F5 moved the motor) |
| 6 | TvSensorPrivacyChangedActivity: values-television names it; SensorPrivacyService starts it per sensor state at user start; it sat in a background task with 3 pending intents. RRO HY450FrameworkOverlay sets config_sensorStateChangedActivity empty (no mic, no camera) | ready |
| 8 | Boot stick not offered as storage: fstab `voldmanaged=usb:auto` commented out (the Google setup offered to format the system stick) | ready |
| 9 | SELinux list for the enforcing step: focus app (platform_app) writes motor_ctrl (sysfs) | noted |
| 10 | **Android audio** (none at all before): `persist.vendor.audio.device=dac` (RPi HAL defaulted to the Pi's vc4hdmi0 via alsa-lib) | fixed live + device.mk; YouTube plays with sound |
| 11 | **AV1 off** (Cedrus has none; ffmpeg's av1 needs a hwaccel; software AV1 drops frames): device/magcubic/hy450/media/ lists, `update="true" enabled="false"` for c2.android.av1 + av1-dav1d (APEX list is read first) | fixed live + device.mk |
| 12 | **VP9/H.264 hardware decode fast enough for 1080p**: kernel 0904 (cedrus allow_cache_hints) + ffmpeg cached CAPTURE buffers (V4L2_MEMORY_FLAG_NON_COHERENT; patch 0003 regenerated). Codec process 85-100 % -> 43-66 % of a core; YouTube 1080p VP9 smooth (user) | fixed live (module + libavutil swapped in) |
| 13 | HDMI app: R8 removed onSignal (NoSuchMethodError, "no signal" stayed) -> proguard.flags keep rules | fixed live (user: text gone) |
| 14 | Widevine L3: service starts and links (32-bit, wv30), DM+FCM entries accepted by VINTF; registration needs hwservicemanager from the build (PRODUCT_HIDL_ENABLED adds its binary + framework manifest entry; a hand-started copy refused: "HIDL is not supported") | verify after the build |
| 15 | **YouTube with Widevine L3** (both GPU images failed: Cobalt treats com.widevine.alpha as L1 and wants "<decoder>.secure"). (a) ffmpeg_codec2 patch 0009: c2.ffmpeg.{h264,hevc,vp9}.decoder.secure (same software/Cedrus decoders); media_codecs_ffmpeg_c2.xml lists them with secure-playback required. (b) frameworks/av patch 0008: CCodecBufferChannel gives c2.ffmpeg.*.secure the non-secure L3 decrypt path. (c) device.mk android.hidl.memory@1.0-impl.vendor + vintf/hidl-memory-ashmem.xml (BoardConfig DEVICE_MANIFEST_FILE): the 32-bit Widevine service maps decrypt buffers via IMapper/ashmem, which the framework manifest only lists up to FCM 8 -> every decrypt was ERROR_DRM_CANNOT_HANDLE | verified live 2026-12-06 (bind mounts): license OK, 1080p VP9 Widevine plays on c2.ffmpeg.vp9.decoder.secure; FCM entry added, checkvintf COMPATIBLE |
| 16 | **Mali GPU clock fixed at 696 MHz**: init.hy450.rc `on property:sys.boot_completed=1 && property:ro.hardware.egl=mali` writes devfreq min_freq 696000000 (simple_ondemand got no load and sat at 174 MHz; thermal still lowers max_freq) | in source |
| 17 | **HDMI app on Mali**: R8/GR88 import refused by the closed library (EGL_BAD_MATCH; it lists R8 but not GR88); fallback imports the frame whole as NV16 into an external texture with BT.709 narrow-range hints (NV12 with doubled chroma pitch as a second fallback); Panfrost keeps R8/GR88 | verified live 2026-12-06: NV16 imported, ~57 fps, laptop desktop with correct colours |
| 18 | **Input-boost Power HAL** (replaces AOSP's no-op power-service.example): INTERACTION -> CPU floor ~1200 MHz (or top-app uclamp up) for ~150 ms; LAUNCH -> 1320 MHz for the launch; ADPF hint sessions -> per-thread uclamp for HWUI render threads; screen off -> no boosts. Start from hardware/interfaces/power/aidl/default; SELinux rules for cpufreq/cpuctl writes on the enforcing list. Test live by swapping the service binary; measure Settings benchmark + first-frame latency after a key press | planned (user 2026-12-07) |

**Live tests passed 2026-12-06 (user):** standby via KEYCODE_SLEEP/WAKEUP (light 0/1, lamp + fan off/on), power key on
remote and projector, focus keys on the remote (lens moves, "Focus +/-"), HDMI picture + laptop sound, YouTube VP9
1080p smooth with sound. Audio: 6 "dropping 4096 frames" only at stream start, 0 underruns over 22 M frames.

**Build decision 2026-12-06:** next build = the Mali image only (re/newos/182_build_mali.sh); Panfrost image + the
comparison once the Mali image runs without kinks.
| 7 | Anything the hand tests of the running build turn up (HDMI picture/sound, YouTube decode, standby) | open |

Not build items (tests on the running build): CPU 1416/1512 soak, speaker level by day, HDMI with the laptop,
YouTube hardware decode, standby with the power key. Later (decided): sensors HAL/keystone, Bluetooth pairing,
SELinux enforcing, crust deep standby, eMMC install, public repo update.

## Fixes (Panfrost image)

1. **Power key = standby, option (b)** (decided 2026-12-06): no suspend; lamp + fan off while the screen is off.
   - Kernel: hy310-board-mgr gets a writable control for its fan/lamp power GPIO (DT `fan/fan0/fan-power-gpio =
     <&pio 1 5 0>` = PB5; today the driver only switches it in its PM suspend/resume callbacks).
   - init.hy450.rc: `on property:debug.tracing.screen_state=1` -> PB5 off, `=2` -> on (PowerManager sets it;
     2 = on measured).
   - drm_hwcomposer: power-off as a full teardown (ACTIVE=0 + MODE_ID=0 + CRTC_ID=0), because the simple-KMS CRTC
     check refuses ACTIVE=0 with the mode kept and no primary plane ("primary plane missing", -22).
   - Remove the debug wake lock (hy450debug) and `svc power stayon true` for normal builds.
2. **Speaker on at boot**: `Line Out Playback Switch` on, `Line Out Playback Volume` = level to pick by day
   (8/31 was "quite loud" with a -15 dBFS tone; probably 4-6). Speaker Switch On, DAC 63 as today.
3. **Thermal like stock**: start control at ~80 C, target 105 C, critical 115 C (ours: passive 75/85, critical 105;
   the board idles at ~70 C, so the CPU is capped almost all the time).
4. **CPU OPPs of our unit** (stock, measured): 1200 @ 0.96 V, 1320 @ 1.00 V, 1416 @ 1.06 V, 1512 @ 1.10 V. Our DT
   now: 1008 @ 0.94, 1104 @ 0.96, 1200 @ **1.00**, 1296 @ **1.06** - more voltage than stock for the same clock.
   Validate 1416/1512 with a long memory stress test (the HY310 corrupted memory at 1416).
5. **GPU 700 MHz** for our bin (SID word 0 = 0x03400040 here; stock reports opp_table_name 0x000a0040) at 0.96 V.
6. **Apps compiled ahead of time** (speed-profile for system apps and system_server; today "verify" only).
7. **zram on**: `swapon_all /vendor/etc/fstab.hy450` (fstab already has zram0 50 %).
8. Time zone Europe/Amsterdam (persist.sys.timezone), remove iowatchdogd (automotive, restarts every 5 s),
   drop the 5 s pause in preinit.

## Mali variant (separate image, then the same benchmark as own-os-performance.md)

- Arm gralloc r54p3: scanout buffers must come from contiguous memory. It picks the CMA heap only for
  GRALLOC_USAGE_HW_FB, and by the name "linux,cma"; our kernel's CMA heap is **/dev/dma_heap/default_cma_region**,
  root 0600. Patch: heap name, HW_COMPOSER/composer-target usage -> CMA, ueventd permission for the allocator.
- Check at first run whether gralloc chooses AFBC for the client target (our AFBD driver scans linear only).
- kbase g29p1 was rebuilt for tree fc9dfc99 by 176 (rc=0).

## Not in the next build, to research / decide

- **Hardware video decoding (decided: build it)**: only software codecs today (c2.android + c2 ffmpeg). The Cedrus V4L2 stateless
  decoder (video0) is not connected to Android; needs a Codec2 V4L2 stateless HAL (e.g. GloDroid's aospext).
  Stock decodes in hardware. Important for a projector.
- **Apps (decided 2026-12-06): Play Store + YouTube.** Needs a Google apps package for Android TV 17 (+ uncertified-device registration to sign in).
- **Sensors HAL** for the stk8ba58 (Android lists no sensors) - for auto keystone / orientation.
- **Standby timer (decided): 5 min idle -> screen off -> lamp/fan off.** screen_off_timeout 300000, no screensaver.
- HDMI input (tvcap bound, no V4L2 capture node), keystone, focus app (motor sysfs ready), Bluetooth pairing.
- **CPU idle states (researched 2026-12-06)** - today the cores only WFI between tasks (`CONFIG_CPU_IDLE` not set,
  no `idle-states` in the DT, `/sys/devices/system/cpu/cpuidle` missing). Stock powers cores down when idle.
  - Stock (DT `re/newdrivers/gpu/dt_h713may.dts`, kernel `ARM_PSCI_CPUIDLE=y`): `cpu-sleep-0` psci param 0x10000,
    entry 46 us / exit 59 us / min residency 3570 us; `cluster-sleep-0` param 0x1010000, 47 / 74 / 5000 us; both
    `local-timer-stop`. Stock BL31 (ATF v1.0) has the afflvl0/afflvl1 suspend code.
  - **Our BL31 already offers CPU_SUSPEND** (tfa-h713 patch 0004, in `build/out/bl31.bin`): WFI retention, and a
    CPU-level powerdown that reuses the CPU_OFF path (GIC cpuif off + CPUIDLE hardware). The powerdown **resume was
    never tested** (commit text). Cluster level is accepted but only the core goes down (no cluster/L2 off), so a
    cluster state gives nothing; `sunxi_idle_states.c` is empty, so BL31 does not add states to the DT itself.
  - Timer: `GENERIC_CLOCKEVENTS_BROADCAST=y`, NO_HZ_IDLE; arm64 falls back to the hrtimer broadcast, so
    `local-timer-stop` states work without an extra broadcast timer node.
  - **Plan:** kernel `CPU_IDLE`, `CPU_IDLE_GOV_MENU`, `ARM_PSCI_CPUIDLE`; DT (patch 0900) one state `cpu-sleep-0` with
    stock numbers on all four cpus (no cluster state). Escape hatch: `cpuidle.off=1` via 175's `EXTRA` cmdline.
    Test: boot, `cpuidle/state*/usage` rising, IR/ADB responsive for an hour, then the idle temperature vs ~70-72 C today.
    **Result 2026-12-07 [C]:** with cpuidle on the kernel hangs before the display driver loads (1 boot of 2c with the stick in - two other attempts never got the stick; with the stock vdd-cpu ramp 25); the same boot with `cpuidle.off=1` is fine. **Fixed 23:15 [C]:** BL31 used CORE_CLOSE (core off for good); TF-A 0033 uses the vendor's power-down-on-WFI bit and sets core 0's AArch64 bit; all four cores verified, idle 87 -> 77 C; cpuidle.off=1 removed from BoardConfig.
  - Expected gain is modest (WFI already clock-gates; powerdown removes core leakage, maybe 0.1-0.3 W and a few C at
    idle). The lamp dominates power; this is for idle temperature, not the power bill.
  - Measured idle on the old running build (2026-12-06): schedutil, 73 % of time at 480 MHz, load 0.2, 70-72 C.
- Lamp brightness: **not possible in software** (PWM not wired to the LED, tested 2026-12-02) - drm_hwcomposer's
  EACCES on the backlight is harmless.

## Widevine L3 (decided 2026-12-06: in the next build, together with the Mali comparison)

- Legitimate source: this unit's own stock L3 (Magcubic's identity): vendor/bin/hw/android.hardware.drm@1.3-service-lazy.widevine
  + vendor/lib/libwvhidl.so (2.1 MB, wvcdm) + libprotobuf-cpp-lite-3.9.1.so - **all 32-bit ARM, HIDL drm 1.3** (ota-work/tree/july).
- Needs: kernel CONFIG_COMPAT=y (off now); a 32-bit secondary arch in the build (TARGET_2ND_ARCH; 32-bit libbase/libhidl/
  libbinder/libcrypto/drm@1.x); VINTF: Android 17 still has DrmHalHidl, but the 202504+ compatibility matrices list
  android.hardware.drm as AIDL only, and our vendor manifest is target-level 202604 -> lower the target level or find
  another way to admit the HIDL service. Value: not needed for YouTube; Netflix/Disney+ at best SD on an uncertified device.

### Prepared 2026-12-06 (morning) for the next build (Mali comparison + L3)
- Mali: patch 0006 (vendor/arm/wsialloc: CMA heap name default_cma_region), device.mk Mali branch sets
  soong_config arm_gralloc gralloc_use_contiguous_display_memory + gralloc_hwc_fb_disable_afbc (SF's client target
  carries COMPOSER_CLIENT_TARGET = GRALLOC_USAGE_HW_FB), ueventd rule /dev/dma_heap/default_cma_region 0666 system graphics.
- L3: kernel CONFIG_COMPAT=y (149_android_gki_userspace.config + active board/android.config); BoardConfig
  TARGET_2ND_ARCH arm (apps/zygote stay 64-bit via core_64_bit_only.mk), system partition 3072M,
  BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES; re/newos/186_widevine_l3.sh stages the stock service + 17 stock 32-bit
  libs (2 vendor + 15 VNDK v30; LLNDK from our 32-bit build) into local vendor/magcubic/hy450-widevine with an rc
  (LD_LIBRARY_PATH=/vendor/lib/wv30) and stock's VINTF fragment; own device FCM (framework_compatibility_matrix.xml:
  RPi's ffmpeg c2 + optional HIDL drm 1.3 widevine); sepolicy hy450_widevine (hal_server_domain hal_drm, permissive).

## HDMI input (planned after the Mali/L3 build) - findings 2026-12-06
- Driver sun50i-h713-hdmirx (=m, built) is left out of the vendor modules on purpose by re/newos/160 ("waits for the HDCP
  key"). Source (h713_hdmirx_load_hdcp_key): the HDCP 2.2 key is a firmware file `hy310-hdcp22.bin`, exactly 912 bytes,
  requested with request_firmware(); without it the THal_Vp_SetHDCP22Key step is skipped. The "wait" is the 60 s user-helper
  fallback on desktop Linux; on Android ueventd answers a missing file at once -> expected to load fine without a key
  (HDCP-free sources work; HDCP 2.2 sources need the key).
- This unit's secure storage (eMMC 0x600000, in backup/): standard sunxi store objects (3176 B: magic 0x17253948, name,
  re_encrypt 0, version 1, actual_len, data). hdcpkey 396 B, hdcpkeyV14_hash 6 B, **hdcpkeyV22 988 B = 76 B low-entropy
  header (contains the name) + 912 B key material** (the driver's size), hdcpkeyV22_hash 6 B printable (not a hash of the
  payload in md5/sha1/sha256/sha512). Candidate key file = the 912 B payload; verify by HDCP 2.2 authentication with an
  enforcing source. It is this unit's own key: local only, never published.
- Also needed: Android TV input HAL (tv_input) so the HDMI source appears as an input; sunxi-decd.ko is shipped but not loaded.

## Build 2 (after the 2026-12-07 Mali image; user decision 2026-12-07)
| # | Item | State |
|---|---|---|
| B1 | **eMMC install replacing stock** (boots like stock, FEL kept via boot0's RTC marker): [own-os-emmc-install.md](own-os-emmc-install.md) | design; test path = stock `fastboot boot` |
| B2 | **Keystone + auto keystone**: patches 0020/0021 (SurfaceFlinger warp + 1050), HY450Keystone app; auto off until the axes are measured ([keystone.md](keystone.md)) | **integrated** 2026-12-07; device checks: accel poses, throw ratio, IIO path |
| B3 | **Picture modes / PQ**: patch 0030 (drm_hwcomposer LUT), HY450Picture app, HDMI app controls; settings in sys.hy450.pq.* (system_ext property, SELinux-correct for enforcing) ([picture-quality.md](picture-quality.md)) | **integrated**; device check: README test B (does GAMMA_LUT reach the UI plane) |
| B4 | **AV1 in hardware**: DT &av1 okay (in our dts / 0900), kernel 0911, CONFIG_VIDEO_HANTRO, ffmpeg 0040 + codec2 0041, c2.ffmpeg.av1(.secure) in the codec list; VE clock 600 -> 432 MHz ([video-decoding.md](video-decoding.md)) | **integrated**; device check: hantro probe, AV1 test files |
| B5 | **Audio**: patches 0050-0052 (played position, card by ALSA id, sound modes), hy450_audio_mixer.sh + init.hy450.audio.rc (replaces the tinymix lines) ([audio.md](audio.md)) | **integrated** (route stays codec/dac); device checks A-E at low volume |
Parallel sessions write only their own folders/patch numbers (keystone 0020-29, PQ 0030-39, AV1 0040-49, audio 0050-59) and hand the lead a list of shared-file changes.

## Morning test plan (2026-12-07)
Images: build 1 = images/hy450m-usb-build1-8e75d3ca.img.gz (tonight's planned build), build 2 =
images/hy450m-usb-build2-63c5c013.img.gz (build 1 + keystone, picture modes, AV1, audio; SELinux-correct picture properties), chain-load test =
images/hy450-chain.img. Stick updates keep the login (re/newos/190, boot/system/vendor only).
1. Stick in the PC -> write build 1 (190, raw image ~/build/h713/hy450m-usb-build1-8e75d3ca.img) -> FEL boot.
2. Build 1 checks over ADB: CPU cap 1320 + no freeze over normal use; GPU 696 + always_on; DEVICE composition;
   Power HAL running (key -> 1200 MHz floor); Settings benchmark (2 runs, screen ON); thump gone (user listens);
   YouTube Widevine VP9; HDMI NV16 picture; `adb reboot efex` -> FEL (needs the cable afterwards).
3. Build 2 on the stick (190 again) -> the sessions' device checks: keystone (accel poses, throw ratio, IIO path;
   wiki/keystone.md), picture test B (GAMMA_LUT on the UI plane; picture/README.md), AV1 (hantro probe, test
   files; wiki/video-decoding.md), audio A-E at low volume (audio/TEST-PLAN.md).
4. Chain-load (no write): stock -> `adb reboot bootloader` -> `fastboot boot images/hy450-chain.img` with the stick
   in; watch logo -> kernel -> Android without FEL.

## Fixes found in the build 1 device test (2026-12-07)
| # | Fix | State |
|---|---|---|
| T1 | Power HAL file label (`hal_power_default_exec` in sepolicy/file_contexts) + `interface aidl` line: without it SurfaceFlinger waits for IPower forever (black screen) | in source; on the stick by xattr |
| T2 | FEL-marker DT block (`&rtc fel-mode-magic@8` + `reboot-mode-fel`) hangs the kernel before preinit: under `#if 0`; regenerate patch 0900 (34_addboard.sh) and rebuild the kernel; re-enable only after its own test boot | in source (dts), 0900 not yet regenerated |
| T3 | Boot logger (bootlog/, debug builds): logcat + dmesg + hang stacks on hy450_boot from post-fs | in source; on the stick |
| T4 | 175 picks the newest kernel tree: use `KTREE=<hash>` matching the stick's build (build 1 boots with fbe0a05a until T2 is rebuilt) | 175 updated |
| T5 | Before SELinux enforcing: hal_power_default needs sys_nice + cpufreq/uclamp rules; bootlog `mounton` on /mnt/vendor/hy450log | to do |

## Measured on build 1 (2026-12-07 13:15-13:30, kernel fbe0a05a, USB stick) and what to improve
| Area | Measurement | Improvement (ranked by gain) |
|---|---|---|
| **Video playback** (YouTube 1080p VP9) | VP9 decodes in hardware (cedrus via v4l2request), but `c2-service-ffmpeg` uses **56 % of one core** copying/converting each frame NV12 -> YV12 into a CPU-mapped gralloc buffer; YV12 can't be scanned out (afbd takes NV12/NV16), so drm_hwcomposer fails `could not create drm fb -22` **every frame** (961 times) and SF composes the video with the GPU (19 % CPU). Total ~43 % of 4 cores, **93 °C** (CPU throttle trip 95 °C) | **I1** output NV12 (not YV12) from ffmpeg_codec2 for hwaccel frames, in a buffer HWC can scan out -> device composition, no GPU pass; later zero-copy (v4l2 capture into gralloc dma-bufs). **I2** drm_hwcomposer: don't retry an import that failed for the same buffer/format each frame (log spam + wasted ioctl) |
| **Storage** | Stick (usb-storage, USB 2.0 high-speed): 13 MB/s sequential, ~1.2 ms per 4 KB read (3.3 MB/s); I/O pressure during app starts `some` 55 % / `full` 30 %. Internal eMMC (HS400): **146 MB/s** sequential, 21 MB/s at 4 KB (6.5x) | **I3** the eMMC install removes most of it (cold starts: YouTube 4.9 s, Play Store 3.4 s on the stick). Until then: don't log to /data on the stick (I5) |
| **UI** (Settings DPAD benchmark, 2 runs) | **7.9 / 10.7 % janky** (was 11.1/12.0 live last night), p50 16-19 ms, p99 105-200 ms, slow-issue frames 27-38; Settings warm start **706-794 ms** (was 1206-1384 on 12-06) | p99 tail: next framestats round once on eMMC (I/O stalls distort it now) |
| **Idle CPU** | ~9 % of 4 cores busy at idle (0 frames drawn): `sugov:0` 8.6 %, SF `app` EventThread 5.4 % with 0 frames (a client keeps requesting vsync; launcher 3.8 %) | **I4** schedutil `rate_limit_us` 486 -> ~2000-4000 (fewer frequency switches; measure UI jank before/after); find the vsync requester (`dumpsys SurfaceFlinger --vsync`/EventThread connections) |
| **Logging** | Two loggers: init.hy450.rc `hy450_logcat` (logcat -b all to /data/hy450, 8x4 MB, permanent) + the new bootlog on hy450_boot | **I5** keep one: bootlog on hy450_boot for every debug boot; drop or stop `hy450_logcat` after boot_completed (it writes to the slow stick continuously). Note: /data/hy450 already existed during the black-screen boot and wasn't checked - check it first next time |
| **Thermal** | Idle 80-83 °C (stock screensaver 78 °C; fan fixed 2430 rpm in hardware); video 93 °C | **I6** our DT runs more voltage per OPP than stock (1200 MHz 1.00 V vs 0.96 V): use stock's voltages; CPU idle states still off (cpuidle.off=1). Both lower heat |
| **Memory** | 1.9 GB, ~600 MB available, 300 MB in zram swap; 23 am_kill since boot | fine for now; revisit with I1 (fewer buffers) |
| **SELinux (for enforcing later)** | 91 denials: /dev/mali0 is labeled `device` (surfaceflinger, apps), allocator tmpfs, hy450_widevine -> mediadrm_vendor_data_file, bootlog mounton | **I7** label /dev/mali0 `gpu_device`; allocator tmpfs rules; widevine data dir rule |
| **Framework restart** | plain `stop; start` breaks audio (no output thread) and codecs ("video format not supported") | re/newos/193_restart_framework.sh (audio HAL + codec services restarted in order); not yet run end to end |

## Build 2b (started 2026-12-07 13:40, re/newos/194_build2b.sh -> log ~/build/h713/build2b-*.log)
Build 2 + the fixes from the build 1 device test: T1 Power HAL label + interface line, T2 FEL-marker DT block
under `#if 0` (0900 regenerated), T3 boot logger, I5 old /data and /metadata loggers removed, I1 patch 0042
(ffmpeg_hwaccel maps hw frames instead of copying them: memmove 24 % + page faults ~30 % of the codec service in
simpleperf), I2 patch 0031 (drm_hwcomposer skips formats no plane can scan out). Not changed: schedutil rate
limit (I4 measured, no gain). Verification: re/newos/195_verify_mali_image.sh (62 earlier checks + 14 for 2b).
Device test after it: boots (bootlog on hy450_boot), YouTube CPU of the c2 service vs 56 % today, no
"could not create drm fb" lines, then the build 2 session checks (keystone, picture, AV1, audio).

### Build 2b device round (planned 2026-12-07 15:00)
FEL: `HOME=~ RAMP=25 KTREE=7dfc8f9a P=~/aosp17/out/target/product/hy450m bash re/newos/175_run_android_fel.sh`
(stock vdd-cpu ramp delay, build 2b kernel; dry run checked: ramp 25, av1 okay, no FEL-marker node).
0. Checks: boot_completed, bootlog boot-N dir growing, /proc/device-tree/regulator-vdd-cpu/regulator-ramp-delay = 25,
   max 1320, Power HAL running, no "could not create drm fb".
1. `svc power stayon true` (reset at the end), music volume 1.
2. YouTube VP9 1080p 30 s: c2 service CPU (build 1: 56 %), temps, drm fb errors.
3. codecbench on all clips except HEVC10 (moved aside).
4. VLC from the Play Store (user OK 2026-12-07), on-screen playback of the clips.
5. Cool down below 80 C, then HEVC10 paced alone, 3 runs, at the 1320 cap (build 1 hung on the first).
6. If clean: cap 1512 live, 10 min of the old freeze load (YouTube + UI + codecbench loop).
Logs if anything hangs: bootlog on hy450_boot (logcat + dmesg every 5 s for 15 min, logcat after), hy450log.

## Video: plan to reach stock's performance (2026-12-07)
Where the time goes today (build 2b, simpleperf + codecbench): the VE decodes in hardware into its own buffers;
the codec service then copies/converts every frame (NV12 -> YV12, swscale) into a CPU-mapped gralloc buffer;
YV12 cannot go on a display plane, so SurfaceFlinger composes the video with the GPU. Stock decodes straight
into buffers the display can show.
| Step | What | Expected gain | Size |
|---|---|---|---|
| V1 | **Written + live-tested (patch 0043):** NV12 output works, colours OK; decode speed unchanged; YouTube still GPU-composed because AFBD has one plane (V8). Original plan: Output NV12 (not YV12) from ffmpeg_codec2 into CMA buffers with HWC usage: plain row copies instead of a deinterleave, and the afbd plane can scan NV12 out -> device composition, GPU and SF idle during video | SF 19 % -> ~2 %, codec service -20-30 %, cooler | small-medium |
| V2 | Zero-copy: the VE decodes directly into gralloc buffers from the codec's output pool (v4l2-request capture queue with V4L2_MEMORY_DMABUF on gralloc NV12 buffers) or the decoder's dma-bufs are handed out as graphic blocks | removes the last per-frame copy: codec service near stock (12-24 % of a core), 4K limited by the VE itself | large (ffmpeg hwcontext + ffmpeg_codec2) |
| V3 | ~~AV1 allocation failure~~ **fixed: kernel patch 0912** (no DMA_ATTR_NO_KERNEL_MAPPING with cache hints), verified live: AV1 1080p 77 fps, YouTube AV1 on the AV1 core | AV1 in hardware for YouTube | done |
| V4 | **Deferred:** the AV1 core stalls above 432 MHz on the shared clock; upstream gain +13 % (4K HEVC 49->55), useful only after V2. VE clock back to 600 MHz when no AV1 stream is open (432 with the AV1 node on) | +39 % engine speed: HEVC 4K30 needs it | small-medium (cedrus) |
| V5 | ~~VP8 decodes 0 frames~~ **not a bug**: codecbench's 1 MB input buffer vs a 1.16 MB test keyframe; VP8 on cedrus 47 fps | - | done |
| V6 | CPU idle states + stock voltages | lower temperature during video (stock 75-79 °C vs our 86-93) | medium |
| V7 | HEVC Main10 as P010/10-bit when needed; MPEG-4 part 2 stays software (cedrus has no MPEG-4) | correctness | later |
Order: V1 (next build), V3/V5 (debug on the device), V2 (own project), V4/V6 alongside.
| V8 | **Overlay planes in the AFBD display driver** (new 2026-12-07): it is simple-KMS with one plane, so any screen with two layers (video + app UI) is composed by the GPU; stock's display engine uses separate hardware layers. With 2+ planes, NV12 video (V1) goes on its own plane | SF 19 % -> ~2 %, GPU idle during video, cooler | large (kernel display driver) |
V2 realistic size (2026-12-07): the robust design (as in ChromeOS v4l2_codec2) has the VE decode into buffers from the
codec's output pool (dma-buf import into the v4l2 capture queue), because decoder buffers handed to SurfaceFlinger
directly have no release callback back to the decoder (it would overwrite frames still on screen). That means
reworking the v4l2-request hwcontext's buffer ownership: a multi-day project, best done as its own task.



## Build 2e: the install build (planned 2026-12-11)
Decisions (user, 2026-12-11):
- **Partitioning as planned** (own-os-emmc-install.md): stock partitions kept, UDISK 26.7 -> 2 GiB (stock stays
  bootable as a fallback by writing its boot_a back), ours: hy450_boot 64 MiB, system 4 GiB, vendor 512 MiB,
  metadata 16 MiB, **userdata 20.1 GiB**. No performance or boot-time cost (unused partitions are never read).
- **Apps:** keep Play Store (only for app updates), Chromecast built-in, Google Assistant/voice search + Google TTS
  (the Assistant speaks with it), GMS core, launcher, WebView. Left out in 185_gapps_atv.sh (EXCLUDE):
  TVRecommendations, GoogleCalendarSyncAdapter, TalkBack, Backdrop, TvFeedbackConsent, GoogleFeedback. The setup
  wizard stays (needed after a factory reset) but hy450_defaults.sh switches it off on every boot once
  user_setup_complete=1. DrmProbe uninstalled from the running data (2026-12-11).
- **Keep the login:** copy the stick's hy450_userdata (+ metadata) into the eMMC partitions at install (resize2fs to
  20.1 GiB) instead of a fresh setup.
Contents beyond 2d: kernel 0920 (gain for the HDMI ring), 0921 (panel VTotal matched to the source), composer 0054
(HDMI direct path, rev 2), HY450Hdmi direct mode rev 2 (debounce); eMMC boot (fstab/by-name from mmcblk0 only,
boot_devices = the eMMC controller, preinit without the stick wait), quiet boot (logo -> boot animation, no
console=tty0, no FEL wait), bootlog size cap (hy450_boot filled up on the stick), chain image (mods/emmc-install
stub + kernel + stock-firmware DTB + ramdisk) rebuilt with this kernel. After 185 changes: delete
out/.kati_stamp-aosp_hy450_tv_mali (Kati did not re-run after .mk changes, build 2d).
Order: build -> no-write rehearsal (stock fastboot boot chain.img, Android from the stick: stock BL31 compatibility,
CPU idle, poweroff/reboot/efex, HDMI, 0920/0921) -> install with the user's OK.
**Status 2026-12-11 05:40: build 2e built, checker clean, not yet on any device.**
- Image `images/hy450m-usb-build2e-e453ac83.img.gz` (+ .sha256; raw sha256 e453ac83e5ddc6d5...), kernel tree ecfeb92b
  (staged Image sha256 ec9b54ca...), built by `re/newos/207_build2e.sh` (185 gapps -> 34 -> Kati stamps deleted ->
  182 -> 195). Kati re-ran (ninja 05:14, newer than BoardConfig/device.mk/gapps.mk).
- Checker 195: 116 OK; only FAILs are the known 0044/0045 reverse-check false alarms. 2e section: 0920 in the
  tree, 0921 in the afbd module ("panel VTotal"), composer has "HY450 primary fill" + hdmi_ring, HDMI apk with direct
  mode and newer than its rev-2 source, gapps left out (TVRecommendations, calendar sync, TalkBack, Backdrop,
  GoogleFeedback) and kept (Tubesky = Play Store, PrebuiltGmsCorePano, Katniss = Assistant, GoogleTTS, TVLauncher,
  AndroidMediaShell = Chromecast), bootlog cap, defaults (setup wizard off), boot.img in stick mode, preinit switch,
  chain images (209: 0 failures).
- **Not left out: TvFeedbackConsent** - it is AOSP's (device/google/atv/products/atv_system_ext.mk), not in the gapps
  zip, so 185's EXCLUDE cannot remove it; needs a product-level removal or a `pm disable-user` in hy450_defaults.sh
  in a later build.
- Chain images (191, in ~/build/h713/emmc-plan/, see own-os-emmc-install.md "Build 2e"): chain-usb cbb8068a,
  chain-usb-noidle 9d49f6ba, chain-usb-quiet cfe86b4b, chain-emmc-fastboot 26209936, chain-emmc cd602ea6.
- Install tool: re/newos/210_emmc_install.sh (dry-run default, tested on a model file), installer U-Boot 208.
- Next: 190 writes 2e to the stick (keeps the login), FEL boot or straight to the rehearsal (own-os-emmc-install.md
  "Rehearsal plan"); install only after that, with the user's OK.

## Next build after 2e: performance items (from wiki/performance.md, 2026-12-11)
| # | Item | State |
|---|---|---|
| P1 | init.hy450.rc on boot_completed: background/restricted cpuset 0-1, system-background 0-2, cpu.shares 256/512 | in source (mods + ~/aosp17), live-tested |
| P2 | init.hy450.rc on boot_completed: `cmd connectivity set-chain3-enabled true` + `set-package-networking-enabled false com.google.android.tvlauncher` (debloated home screen; neither survives a reboot) | in source, live-tested |
| P3 | Debloated launcher state is user data (`pm clear com.google.android.tvlauncher` + pick the existing account): kept on the device; a fresh userdata would need it again | done on the device 2026-12-11 |
| P4 | Check after flashing: both P1 values and `get-package-networking-enabled` = deny after a reboot; home screen shows only Search/Home/Apps | open |
| P5 | **No camera service**: `PRODUCT_SUPPORTS_CAMERA := false` moved into aosp_hy450_tv.mk's own body (device.mk's value came too late: inherited files are imported sorted by path, atv_system.mk before device.mk; build 2e shipped cameraserver + CameraExtensionsProxy). get_build_var: both gone, config.disable_cameraservice=true. Check checkvintf at build time | in source (mods + ~/aosp17) |
| P6 | **GApps without Katniss, GoogleTTS, DfuService, AtvRemoteService** (185_gapps_atv.sh EXCLUDE, vendor/gapps-atv regenerated; gapps.mk diff = exactly these four). The launcher's Search tab should disappear with Katniss absent: check | in source (~/aosp17, script in re/newos) |
| P7 | Ad/tracking modules + link checker (com.android.adservices.api, ondevicepersonalization, federatedcompute, statementservice): hy450_defaults.sh switches them off once per userdata (persist.vendor.hy450.debloat=1; set by hand on the current device, where they are already off) | in source |
| P8 | TV Setup switch-off in hy450_defaults.sh did not hold on 2e (setup complete, script identical, setupwraith still enabled; log rotated, cause unknown): the script now records persist.vendor.hy450.setupwraith_off=<time> or failed-<time>. Check after the next boot | in source, to check |
| P9 | Bootloader side: 219 builds the gate U-Boot by default (hy450emmcgate), 220 writes the quiet boot.scr by default (VERBOSE=1 for kernel text), 222 installs the gate ITB 5cc5b976 and accepts the first install's d5429da9; payload u-boot.itb = gate | in source, 224 rehearsal rerun |
| P10 | **Video engine 600 MHz, 432 only while an AV1 stream is open**: kernel patch 0922 (series in ~/build/h713/mainline/patches/kernel, copy in mods/mainline-hy450/patches-av1). Live-tested as modules 2026-12-11 (cap on/off logged, H.264 164 / VP8 142 / VP9 202 / HEVC 236 / AV1 218 fps, ten check clips bit-exact). Check after flashing: `dmesg | grep "VE clock"` = 600 at probe | in series, live-tested |
| P11 | **One-frame boot animation + matching U-Boot logo** (user 2026-12-11: androidtv logo instead of Magcubic): device/magcubic/hy450/bootanimation/bootanimation.zip (last frame of the ATV animation, 1 fps) replaces the 360-frame ATV animation (11.5 s CPU in boot; a boot without animation: enable_screen 33.8 -> 29.2 s). bootlogo.bmp (a93187b8, same 1920x1080 24-bit layout, logo where the animation draws it) is installed by 220 | in source |
| P12 | Check after flashing: boot_progress_enable_screen < 30 s; logo unchanged from power-on to the home screen | open |
| P13 | **Tiled reconstruction on the scaled path**: kernel patch 0923 (after 0922; series + mods/mainline-hy450/patches-av1). Live-tested with 0922 as modules 2026-12-11: HEVC 4K->1080p 52.8 -> 66.0 fps (stock 66.9), H.264 4K 29 -> 33; 20 hash checks (plain + seek, 10 clips incl. resolution changes) identical to the references | in series, live-tested |
| P14 | **AFBC reconstruction for 8-bit H.265 on the scaled path**: kernel patch 0925 (from re/afbc research; 0924 = MPEG-4, pending). Live 2026-12-12: HEVC 4K 65.6 -> 68.5 fps (stock 66.9); 14 hash checks (4K plain+seek, 3840x1600, 1440p plain+seek, 10-bit, 1080p, H.264) identical. Off: sunxi_cedrus.afbc_ref=0 | in series, live-tested |
| P15 | **CRNG seed at pre-init** (hy450seed, mods/mainline-hy450/usbhost/hy450seed.c, built by 191, called by preinit; seed file hy450_boot:/hy450-log/crng-seed): crng init 1.51 -> 0.60 s, second-stage init 1.88 -> 1.17 s (3 test boots) | in source (191 + preinit) |
| P16 | **Boot prefetch** (init.hy450.rc triggers + ro.prefetch_boot.enabled=true): records boot reads once (pack in /metadata/prefetch), replays them as large reads at early-init on later boots. Boot reads ~685 MB of page cache, mostly 4 KiB; zygote waited 2.9 of 3.7 s on eMMC. Check after flashing: second boot after install has /metadata/prefetch/*.pack and a shorter boot | in source |
| P17 | **Performance governor until boot_completed** (init.hy450.rc on init / on boot_completed): min-clock test boot 33.9 -> 33.0 s | in source |
| P18 | Remove plainly useless vendor/system APEXes: com.android.hardware.biometrics.fingerprint.virtual, com.android.hardware.drm.clearkey, com.android.apex.cts.shim (check none is referenced by VINTF/compat matrix) | to do |
| P19 | Research: trim optional mainline APEXes (uwb, nfcservices, virt, devicelock, healthfitness, webapp, npumanager, profiling, uprobestats, ondevicepersonalization, adservices) - 28 of 53 are on BOOTCLASSPATH/SYSTEMSERVERCLASSPATH, so each needs the boot image/classpath fragments adjusted; payoff: apexd-bootstrap 1.5 s + activation, ~230 MB of boot reads through loop devices, scanApexPackages 0.8 s | research |
| P20 | **Hardware MPEG-4 Part 2 / H.263 - verified live 2026-12-12**: kernel 0924 + Android 0055/0056 (161 must map them). MPEG-4 1080p **151 fps** (software 97, stock 113), B-frames 135 (sw 75), MPEG-quant+resync 133 (74), Xvid B-frames 77 (39), H.263 4CIF 356 (178); paced playback 17 % of 4 cores (software ~3 cores). Picture vs software: not bit-exact by design (MPEG-4 Part 2 allows IDCT differences), 61-72 dB, max diff 2-3, no drift, all 9 clip types; quarter-pel + GMC 65-68 dB -> now default on in 0056; **interlaced: chroma error (47.6 dB, max 102 at frame 5) -> stays off (software)**. Results device-audit/perf-20261211/gaps/m4res | verified live |
| P21 | **Projection mode** (front / rear / ceiling front / ceiling rear; wiki projection.md): kernel 0930 (afbd sysfs `projection`: firmware RPC THal_Vp_Wce_SetMirrorMode word 0/1/3/2 + UI CTRL bit 3), HY450Keystone Projection panel (15 s confirm-or-revert, keystone corner remap), Android 0057 (TvSettings Device Preferences entry; 161 must map [0057]=packages/apps/TvSettings), device.mk: PRODUCT_COPY_FILES keystone/init/init.hy450.projection.rc -> vendor/etc/init; property persist.sys.hy450.projection. Built offline; live test (tools/projection/TEST.md stage A/B) needs the user watching the picture | built, live test pending |
| P22 | **AFBC direct display path for HEVC 8-bit 1080p - verified 2026-12-12**: kernel 0940 (cedrus AFBC capture format 'SXA8') + 0941 (afbd: AFBC on video-0, CTRL 0x83000103, crop top 4), Android 0058 (ffmpeg hwcontext AFBC) + 0059 (ffmpeg_codec2 AFBC zero-copy blocks, default on, persist.vendor.ffmpeg_codec2.afbc=false turns it off; default flip not yet rebuilt). ~272 fps median vs stock 256 / linear 226, bit-exact, Mali samples it identically, **user confirmed on the panel**. 161 maps 0055-0059. Open: ~1 s firmware record timeout at a linear<->AFBC switch; 10-bit/H.264 no AFBC | verified live |
| P23 | Boot investigations left: TvInputManagerService boot phase 393 ms (= waiting on AudioService's lock while AudioService restores stream volumes: every IAudioPolicyService.setStreamVolumeIndex takes a suspend wakelock, 5-20 ms per ISystemSuspend.acquireWakeLock here; look at the suspend service / /sys/power/wake_lock cost), NetworkStats 319 ms, AudioService lock contention ~0.4 s, PreloadClasses 2.9 s, WebView RELRO/preload (26 MB read at boot), scanDir /data/app 0.83 s | research |
| P24 | **Trimmed zygote preload list** (device/magcubic/hy450/preload/preloaded-classes, copy rule in aosp_hy450_tv.mk): AOSP list minus 1487 telephony/SMS/phone-number/instant-app/RTP/CamcorderProfile classes. Check at build: our copy wins over base_system.mk's (get_build_var PRODUCT_COPY_FILES); after flashing: Zygote64Timing PreloadClasses < 2.5 s | in source |
| P25 | Smoothness audit (re/smooth/REPORT.md) items to measure and then ship (IR timeout: already 16.4 ms, hardware-clamped - void; KPTI: not affected - void): Power HAL 1512 MHz during interaction + background uclamp.max 50, no regulator wait on voltage decreases (kernel), HWUI app_memory_policy=default, SF work durations, swappiness 100 / page-cluster 0, dex2oat cpu-sets, skiavk experiment, KPTI check, buffer count, VA_BITS 39 / DMABUF_SYSFS_STATS off. **Animation scales stay at 1.0 (user 2026-12-12: keep normal)** | to measure |
| P26 | **Done 2026-12-12: camera baseline 263 ms (mean) -> projector-only HDMI latency ours ~15-20 ms, stock ~150-160 ms**; repo README still to update. **Camera-chain calibration for the HDMI latency numbers** (user 2026-12-12): the published 276-281 / 408-423 ms include the ZV-1 webcam + PC; measure the baseline on the PC monitor and publish projector-only latency (hdmi-latency.md 'To do'); repo README update via the curation script | to do (needs the user's camera) |

## Build 3 = the next build, built 2026-12-12 night - INSTALLED 2026-12-12 13:09 (one-shot update boot)

**Installed and checked 2026-12-12 13:09-13:23** (229 stage/verify/arm/result build3d): update-result DONE, system
3072 MiB written + read back in 3 min 39 s, vendor 384 MiB in 31 s, boot files moved (old ones kept as .prev);
fingerprint eng.user.20261212, kernel 6.18.38, boot files bceed491 / 23823b86 / a93187b8, GP4 clear afterwards.
- P1/P2/P4 OK (cpusets 0-1 / 0-2, shares 256, launcher networking deny). P10 OK (VE clock 600 MHz, 432 cap for AV1).
  P22 afbd up. P21 rc present, keystoneMirrorH=false in front mode. P18 OK (no feedbackconsent / cts shim /
  fingerprint.virtual). 0060: TvSettings holds SHUTDOWN (granted).
- **P12 / P16 / P24 measured:** boot 2 (records the prefetch pack, 449 KB): enable_screen 26.6 s; **boot 3 (replay
  7.2 s in the background): enable_screen 22.0 s** (build 2e: 33.9 s; stock 21.6 s). PreloadClasses 1.67-1.69 s.
- **P8 cause found: hy450_defaults.sh never ran on any build.** (1) the file had CRLF line endings in the build
  tree, so sh failed on line 1 (init: exit status 1 after 0.08 s, no log); (2) as uid system `settings put` throws
  a NullPointerException (no calling package for uid 1000), so the standby/screensaver/focus-service defaults would
  have failed too. Fixed in source: LF (hy450_defaults.sh, init.hy450.rc), init runs it as `shell shell`, and 161
  now strips CRs from every .sh/.rc it syncs. Applied once on the device by hand (CR-stripped copy run as shell):
  setupwraith disabled, screen_off_timeout 300000, screensaver off, HY450Focus accessibility service on,
  persist.vendor.hy450.defaults=1. Until the next build the vendor copy is still CRLF (it does nothing; the
  values are set).

Build notes (written the night before):
**Install payload: `images/update-build3d/`** (one-shot update boot, no FEL: own-os-emmc-install.md "Updating the
installed system without FEL"; `re/newos/229_stage_update.sh check|stage|arm|result build3d`, arm = the partition
write, user's OK first). Fallback payload `images/update-build3/` = the same kernel without round 2 (no 0022/0060/P18,
P24 + projection rc missing, unchanged fingerprint).
- Kernel tree c5d8f898 (series through 0941: 0922 VE 600, 0923 tiled, 0924 MPEG-4, 0925 AFBC recon, 0930
  projection sysfs, 0940/0941 AFBC capture + display), Image bceed491, release 6.18.38; modules + kbase rebuilt
  (176: 0 errors). Ramdisk (191) with hy450seed + hy450update; DTB 23823b86; androidtv bootlogo a93187b8.
- Android: 0055-0060 + 0022 applied; fingerprint now `.../eng.user.20261212` (BUILD_NUMBER per build day, set by
  234: the default `eng.user` never changed, so a kept /data could reuse a stale package cache).
- build3d payload: system raw 3 GiB, vendor raw 384 MiB (UPDATE.SUMS, SHA256SUMS in the folder; checked).
- Content check `re/newos/233_check_build3.sh` (LABEL=build3d): all OK - P1/P2, P5, P11, P15, P16, P17, P20/P22
  (codec2 AFBC + MPEG-4, cedrus SXA8), P10, P21 (rc + Settings entry), P24 (our preloaded-classes byte-identical),
  P18, 0060, 0022, updater in the ramdisk. Checker 195: only the known false alarms (0044/0045 reverse check,
  Katniss/GoogleTTS "missing" = left out on purpose in P6).
- Integration bugs found and fixed tonight (each cost a rebuild round):
  - P24: our preloaded-classes lost to base_system.mk's copy. PRODUCT_COPY_FILES order follows where
    inherit-product is called; the rule now sits ABOVE the inherit line in aosp_hy450_tv_mali.mk (get_build_var
    shows ours first).
  - P21: the projection init rc copy rule was missing from device.mk (now added).
  - P18: neither a soong phony's `overrides` nor a Make phony's LOCAL_OVERRIDES_PACKAGES removes anything; an ETC
    prebuilt with LOCAL_OVERRIDES_MODULES does (device/magcubic/hy450/Android.mk, /vendor/etc/
    hy450_removed_packages.txt). Files of modules no longer installed stay in out/ staging and go into the image:
    234 deletes them before the build.
  - 0022: -Wsign-conversion error in Output.cpp (int index into std::array) -> size_t.
- New in build 3 beyond the P-list: **0060** TvSettings Device Preferences -> "Power off" (framework ShutdownActivity
  with its confirm dialog; SHUTDOWN permission; standby through the power gate like `reboot -p`); **0022** +
  HY450Keystone applyMirror: SurfaceFlinger left-right mirror for rear / ceiling-front (transaction 1052, off unless
  persist.sys.hy450.projection = rear|ceiling; GPU composition only in those modes) - the fallback until a hardware
  UI H-mirror bit is found (projection.md; test module tools/projection/hmirtest/hmirtest.ko 13f64db0, built
  against c5d8f898).
- **Device checks after the update** (P4, P8, P10, P12, P16, P22, P24 above), plus: `update-result.txt` = DONE,
  `uname -r` and fingerprint new, Settings shows Projection + Power off, `pm list packages | grep feedbackconsent`
  empty, `dumpsys SurfaceFlinger | grep keystoneMirrorH` = false in front mode; second boot: /metadata/prefetch pack
  present and boot_progress_enable_screen lower.
