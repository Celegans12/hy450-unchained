# HDMI input latency (stock vs ours)

Measured 2026-12-11 on stock (July 2025 firmware), HDMI from the PC. Labels: *[C]* confirmed, *[I]* inferred.

## Method
- `tools/hdmi_latency.py`: a full-screen window on the projector's HDMI output (Windows display 2, X=3440) switches
  black -> white at known times; the Sony ZV-1 (USB webcam, camera index 1, ~27 fps) watches the wall; latency =
  first camera frame past the brightness midpoint minus the window update, 30 flashes per run.
- The absolute number (~410 ms) includes the PC's output frame and the ZV-1's own webcam delay (large), so only
  differences between runs mean something. Run-to-run spread of the same setting: up to ~15 ms.
- **To do (user, 2026-12-12): measure the camera chain itself and correct the published numbers.** The repo README
  presents 276-281 ms (ours) / 408-423 ms (stock) as "HDMI input latency", but they include the ZV-1's USB-webcam
  delay and the PC side. Calibration run: same script, flash window on the PC's own monitor (display 1, a fast
  monitor), camera pointed at that monitor -> baseline B = PC output + monitor + camera chain. Projector HDMI latency
  ~= measured - B (+ the monitor's own few ms). The ZV-1's settings are fixed (user 2026-12-12), so one
  baseline series is enough. Then fix README/wiki tables (keep the stock vs
  ours difference, which is valid as measured: ~130 ms).
- **Camera baseline measured 2026-12-12 02:34 [C]** (device-audit/hdmi-latency-camera-baseline-monitor-20261212-
  023430.txt): flash window on the PC monitor (single display), ZV-1 on the monitor: 30/30, camera 26.0 fps, **mean
  262.9 ms**, median 256.9, stdev 23.2. Projector-only HDMI latency (measured mean minus baseline; the baseline still
  contains the PC monitor's own few ms, so these are upper-bound-ish): **ours (direct path) ~13-18 ms (276.3/281.4
  - 262.9), stock ~152-161 ms (415-423 - 262.9)**: ours ~1 frame at 60 Hz, stock ~9-10 frames.
- Runners: `tools/hdmi_latency_series.ps1` (stock picture modes via tvserver's debug hook,
  `re/newos/stock_pqmode.sh`), `tools/hdmi_latency_lowlat.ps1` (firmware low-latency mode via `tools/lowlat`).
- Raw results: device-audit/hdmi-latency-*.txt.

## Results [C]
| Setting | Mean (ms) |
|---|---|
| standard (TNR 2, SNR 1, DCI 2, black ext 1) | 415.6 |
| game (TNR 1, rest off) | 407.9 / 423.4 (two runs) |
| computer (TNR 0, sharpness 0, rest off) | 415.4 |
| firmware low-latency mode on | 423.0 / 414.9 |
| firmware low-latency mode off | 414.5 / 415.8 |

**No setting on stock changes the HDMI latency measurably** (all within the ~15 ms run-to-run spread).

## How stock's path works [C]
- HDMI -> receiver -> display firmware (MIPS) capture ring (3 slots; tvserver logs the read index cycling 0,1,2
  per frame) -> firmware processing -> AFBD video plane -> panel; Android's UI is laid over it. No GPU, no
  SurfaceFlinger in the video path.
- The firmware reports its display latency via `THal_Vp_GetDisplayLatency` (RPC, no arguments, returns the value):
  **1** on stock, in every mode [C]; unit most likely frames [I].
- `THal_Vp_SetLowLatencyMode` (RPC by name over `Trid_Util_CPUComm_Call`, like `THal_Vp_SetSaturation`) is
  accepted (ret 0) but changes nothing measurable; stock never calls it (`PQControl::setVideoLowLatency` and
  `getVideoLowLatency` in libtvpq are stubs returning 0, no other binary imports it). The firmware string
  "DbVision LowLatency mode changed" suggests it is Dolby Vision low-latency signalling, not a buffer bypass [I].
- Calling the RPCs from another process needs `Trid_Util_CPUComm_Init(0)` (libhalcpucomm) first, as THal_Vp_Init
  does; nothing else of THal_Vp_Init is needed for these calls.

## What this means for our build
- Copying stock's game mode or the firmware low-latency switch gains nothing.
- Our HDMI path today goes through the HY450Hdmi app, a GPU pass and SurfaceFlinger (4 buffers per window) before
  the AFBD plane - extra frames that stock does not have [I, not yet measured]. The lever is to show HDMI on the
  AFBD video plane directly (the afbd driver's `hdmi-ring` mode follows the firmware's capture ring per vsync) via a
  layer the composer recognises (built 2026-12-11 as a ring stand-in buffer, not a sideband stream: see "Direct
  path" below).
- Next measurement: the same rig on our build (current app path), to put a number on our extra delay.

## Direct path (built 2026-12-11, not yet tested on the device)
HDMI on the AFBD video plane in the afbd driver's `hdmi-ring` mode: the plane follows the firmware's capture ring
at every vsync (the driver reads the flip pointers in its vsync handler), so no app, GPU or SurfaceFlinger frame is
in the path any more, as on stock. Test plan and live-swap script: `mods/android-hy450/hdmi-direct/TEST.md`,
`hdmi-direct/device/hd-live.sh`.
- **App (HY450Hdmi, direct mode, default; `persist.sys.hy450.hdmi.direct=0` = old GPU path):** opens the capture
  node without streaming (keeps the firmware's signal-change callback armed, gets source-change events), reads the
  ring geometry (QUERY_DV_TIMINGS + G_FMT: width, height, pitch = INCAP rowbyte), posts ONE NV16 buffer of the
  ring's size with vendor usage bit `GRALLOC_USAGE_PRIVATE_3` (1<<31, unused by Arm gralloc; PRIVATE_0 is Arm's
  FRONTBUFFER) and then does nothing per frame. Signal loss / new geometry: a 16x16 black RGBX buffer first (plane
  off, no frozen frame; the driver republishes the VidDec descriptor only on a plane enable), then the new ring
  buffer. Picture settings go to the firmware controls (V4L2 saturation/hue/sharpness + the TNR/SNR/DCI/black
  extension menus) instead of the shader. The JNI library became a platform build for `<system/window.h>`.
- **Composer (patch 0054):** a buffer with the bit and format NV16 is the ring stand-in (`BufferInfo::hdmi_ring`):
  its framebuffer gets pitch ALIGN(width, 16) (the driver's rule; Arm gralloc pads YUV lines to 128 bytes, so
  1366/720-wide rings would not match otherwise), only a plane with the `hdmi-ring` property takes it, that plane
  is committed with `hdmi-ring`=1 and every other commit/disable sets 0 (so V8's decoded video never inherits the
  mode). The planner never flattens a scene with it and keeps it out of the GPU range; `vendor.hwc.hdmi_ring` =
  on / refused / off tells the app whether to fall back to its GPU path.
- **Primary fill (0054 rev 2, after device test 1):** simple-KMS refuses a commit without the primary plane, so
  when the video plane carries the only layer (ring layer, or V8 video alone) the primary gets a transparent all-zero
  ABGR8888 dumb buffer at zpos 2. Rev 1 failed exactly there (ring `on`, then `refused` one frame later).
- **Measured (device test 2, 2026-12-11) [C]:** direct 276-281 ms, our GPU path 325-344 ms, stock 408-423 ms on
  the same rig. App rev 2: firmware re-detection after each ring enable (-ERANGE "no lock", -ENOLCK) is not treated
  as signal loss any more (it caused a blank/re-post loop every 10-20 s).
- **Kernel: unchanged** (build 2d). Facts it relies on [C, code]: the capture runs from the hdmirx probe on,
  independent of V4L2 streaming (start_streaming only resets bookkeeping); the signal-change callback is armed only
  while the node is open; the first ring enable publishes the descriptor and hdmirx re-arms the capture on the
  descriptor notifier; ring atomic_check wants NV16/NV12 linear, pitch == ALIGN(width, 16), equal pitches, source
  at 0,0, fb <= mode, no downscaling (upscaling SRC -> CRTC allowed, scaled by the firmware's composition block:
  inferred, not measured on the wall); the fb memory is not read in ring mode (only as a fallback when the flip
  pointers are not readable), so its content does not matter.
- **Gralloc [C, code]:** NV16 with SurfaceFlinger's consumer usage (HW_COMPOSER | HW_TEXTURE): the DPU column has
  no linear NV16, so Arm gralloc drops the DPU and allocates for the GPU: linear, stride aligned to 128 bytes
  (1920 and 1280 match ALIGN(w,16); 1366, 720 do not -> the composer's pitch override), CMA heap via patch 0010.
- **Open risks:** each commit with the ring plane re-runs the full afbd plane update incl. a VIDEO_READY wait (the
  flip fast path excludes ring mode) -> UI over HDMI may stutter; 720p sources on the 1080p panel unmeasured;
  under enforcing SELinux the status property needs policy (our build is permissive).

## Frame accounting (2026-12-11) [C]
`tools/ringstat` (out-of-tree module on the afbd flip notifier; `ringstat_run.sh 60`): per panel vsync, did the
capture ring advance by 0 (repeat), 1 (next frame) or 2 (a frame never shown)? Direct path, PC 1920x1080@60:
panel 59.2-59.4 Hz, source 60.1 fps, 0 repeats, **47 skipped in 60 s (0.8/s, 1.3 %)**. The capture keeps every frame;
the panel runs slower than the source. Applies to the GPU path too (it also runs at the panel rate). Fix: panel
timing locked to the source (frame lock; stock's firmware config names CRT_LockOnOff, FRC_Schedule_Mode,
Fixed_HTOTAL_Only, FreeSyncPath) or at least an exact 60.00 Hz panel mode.

## Frame lock research (2026-12-11)
- **Correction of the count above:** 3508 single steps + 47 double steps = 3602 source frames in 60.09 s = **59.94 Hz**
  (the PC sends the TV "60 Hz" timing); panel 3557 vsyncs = **59.19 Hz**. Loss 0.75 frames/s.
- **Our panel (Reserve0 panel_config.ini, re/display/out/r0_ours):** `PanelTimingWorkMode = 2` (fixed H/V totals: the
  firmware's coupling is off), HTotal 2128 (2044..2208), VTotal 1120 (1100..1150), DCLK nominal 143.0016 MHz (= 60.00 Hz
  on paper), real ~141.07 MHz (59.19 Hz measured; the panel PLL is 24 MHz x N / k, N integer). `pwm_vs_lock = 1`
  (backlight PWM tied to vsync). Stock uses the same config -> stock free-runs at ~59.2 Hz too [I: same file, not
  measured on stock].
- **Firmware coupling exists** (display.bin: `freerun_lock.cpp` start/stop freerun lock, `swpll` with
  `kSwpllWorkMode_FixedHTotal/FixedVTotal`, panel vtotal/htotal min/max, `force_freerun`). Upstream measured it on the
  HY300/HY310 (doku/199, 11.10.2026): with `work_mode 0` + a VTotal range + a corrected pclk value the frequency locks
  but the phase is random (1.3-9.5 skips/s there, with their 720p down-scale ring issue), and the per-frame VTotal
  dither (755/756) **flickers**; the HTotal mode makes the picture **darker and darker**. Not usable as is.
  Upstream's other fix (doku/198, EDID with the panel timing first) is for their 720p panel's 1080p->720p loss; not our
  case (1080p panel, no scaling).
- **Candidate for us [I, not tested]:** a fixed VTotal matched to the source rate, no per-frame change: 141.07 MHz /
  (2128 x 1106) = 59.94 Hz, (x 1105) = 60.00 Hz, both inside 1100..1150. Only near-60 Hz sources can be matched (50 Hz
  would need VTotal ~1326 or HTotal beyond 2208). Risk from upstream: a VTotal below the panel's minimum stops the panel
  clock until a restart. Test: write the CRTC VTotal register live (upstream: 0x0514fe08, rewritten by the firmware every
  vsync only in coupling mode), then ringstat.
