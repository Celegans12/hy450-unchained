# HDMI direct path: device test plan (written 2026-12-11, offline, nothing run on the device yet)

Goal: HDMI on the AFBD video plane in its `hdmi-ring` mode (the plane follows the firmware's capture ring at every
vsync, as stock does) instead of V4L2 -> GLES -> SurfaceFlinger -> primary plane. Background and design:
wiki/hdmi-latency.md "Direct path".

## What is in the test build
| Piece | Where | Built file |
|---|---|---|
| drm_hwcomposer patch 0054 (on top of 0030-0032) | `mods/android-hy450/patches/0054-drm_hwcomposer-hdmi-ring-layer-on-the-video-plane.patch`, registered in 161 | `~/aosp17/out/target/product/hy450m/apex/com.android.hardware.graphics.composer.drm_hwcomposer/bin/hw/android.hardware.composer.hwc3-service.drm` (the APEX variant: the device runs `/apex/com.android.hardware.graphics.composer/bin/hw/...`) |
| HY450Hdmi direct mode | `mods/android-hy450/device/magcubic/hy450/apps/HY450Hdmi` (jni/hdmi_jni.cpp, MainActivity, Android.bp) | `~/aosp17/out/target/product/hy450m/system/system_ext/priv-app/HY450Hdmi/HY450Hdmi.apk` (platform-signed) |
sha256 (built 2026-12-11 02:09 / 02:47): composer (APEX variant) revision 2 (03:06) `b8b432dcf45545cefd7653c600f6e0391575f6e91e97af1029b95759c8a640c8`
(rev 1 b003d3c7 failed on the device: simple-KMS "primary plane missing" when the ring layer was the only layer),
apk rev 2 (03:17) `c0fdc5c2eb1aee7d54a81aedd93fa29130a5b340de61fc169961846a40bee417` (rev 1 5dcff90c
looped: blank/re-post on every firmware re-detection). Rebuild: `hdmi-direct/tools/03_build.sh` (log
`~/aosp17/build-hdmi-direct.log`). No kernel change:
build 2d's afbd (`hdmi-ring` property, 0915) and hdmirx drivers are used as they are.

How it works in one paragraph: the app opens the capture node (no streaming), reads the ring geometry
(QUERY_DV_TIMINGS + G_FMT: width, height, pitch) and posts ONE NV16 buffer of that size with the vendor usage bit
`GRALLOC_USAGE_PRIVATE_3` (1<<31) to its SurfaceView / TV session surface; then it does nothing per frame. The
composer sees the bit, gives that buffer's framebuffer the ring's pitch (ALIGN(w,16); Arm gralloc pads YUV to 128
bytes) and puts the layer on `video-0` with `hdmi-ring`=1 (the UI stays on the primary above it). The kernel
publishes the VidDec descriptor on the plane enable; hdmirx re-arms the capture after it. Signal loss or a new
geometry: the app posts a 16x16 black RGBX buffer first (plane off), then the new ring buffer (plane on again =
descriptor republished, which the driver only does on enable).

## Properties
| Property | Meaning |
|---|---|
| `persist.sys.hy450.hdmi.direct` | unset/1 = direct mode (default), `0` = the old GPU path. Read when the HDMI view starts. |
| `vendor.hwc.hdmi_ring` (set by the composer) | `on` = the ring layer is on a plane, `refused` = it would be GPU-composed (the app falls back to its GPU path), `off` = no ring layer |
| `vendor.hwc.use_overlay_planes` | must be 1 (build 2d default); 0 = no video plane = `refused` |
| `sys.hy450.pq.source` | `hdmi` while HDMI shows (CRTC curve), as before |

## 0. Before (logging first)
- Build 2d booted, adb root over Wi-Fi. Crash logging as usual (bootlog running, `logcat -b crash` clean).
- Baseline latency of the CURRENT path (needed anyway, hdmi-latency.md "Next measurement"): start the HDMI app with
  `adb shell setprop persist.sys.hy450.hdmi.direct 0` already set (old app ignores it; fine), PC source 1080p60,
  then `python tools/hdmi_latency.py ours-gpu 30 1 3440 0` (camera index 1, projector = Windows display at X=3440).

## 1. Swap in (one composer restart, framework stopped around it)
From WSL (needs the build outputs; serial default <projector-ip>:5555):
```
cd <project>/mods/android-hy450/hdmi-direct/device
bash hd-live.sh push      # sha256 of both files, pushes to /data/local/tmp/hd/
bash hd-live.sh on        # stop; bind-mount hwc3 over the APEX binary; restart vendor.hwcomposer-3;
                          # audio HAL (effect, audio-rpi) restarted; start; then pm install -r the apk
bash hd-live.sh status
```
Why this order: the composer's rc has `onrestart restart surfaceflinger`, so a composer restart under a running
framework restarts SurfaceFlinger and everything above it; and after a framework restart audioserver needs the
audio HAL restarted first (log 2026-12-06 21:55 / 2026-12-07 13:30, re/newos/193). Doing it all with the framework
stopped is one clean restart. Expect the speaker thump once (audio HAL restart). The app update needs no restart
(`pm install -r` of the same platform-signed priv-app; it keeps its privileged permission as a system-app update).
Check: `boot_completed=1 audio_outputs>=1`; `getprop vendor.hwc.hdmi_ring` = `off` on the launcher.

## 2. Direct mode, 1080p60 source
1. Start HDMI (launcher tile). Expect within ~1 s: picture, `getprop vendor.hwc.hdmi_ring` = `on`.
2. logcat (`adb logcat -s HY450Hdmi drmhwc`): `direct mode on /dev/videoN`, `direct: ring 1920x1080 pitch 1920
   posted (buffer stride 0)` (0 = Arm gralloc reports no single stride for YUV; harmless, the composer uses the
   plane layouts), `direct picture: ...`, composer `HDMI ring layer: on` and once `HY450 primary fill: transparent
   1920x1080 framebuffer N`; `hdmi_ring` must stay `on` (rev 1 went `refused` 18 ms later). No `GPU path instead`.
   With drm.debug: the ring commits carry plane-0 with the fill FB at zpos 2, no `primary plane missing`.
3. dmesg (`dmesg | grep -i -E "afbd|hdmirx|descriptor|release:"`): on the first enable `descriptor window: src
   0 0 30720 17280, dst 0 0 30720 17280` (one line per publication), maybe `republishing the VidDec descriptor
   for the ring 1920x1080, stride 1920`, then hdmirx `release: ... capture enabled directly ... after N ms`. **No
   `V8:` line** (that line is for memory frames only; a V8 line here means the plane is NOT in ring mode). No
   `READY did not clear`, no `firmware did not reprogram the chroma stride`.
4. `dumpsys SurfaceFlinger | grep -A3 -i hdmi` (or the HWC section): the SurfaceView layer `DEVICE`, NV16
   (format 16), 1920x1080 buffer, display frame full screen.
5. Picture: correct colours (not grey: gain is set by hdmirx's re-arm; not green: an all-zero ring/fallback
   buffer is green = "no pixels written"), no tearing, stable. `top -m 8`: HY450Hdmi ~0 %, surfaceflinger and
   the composer ~0 % on a still UI (nothing is composed per frame any more).
6. **Latency:** `python tools/hdmi_latency.py ours-direct 30 1 3440 0`, twice. Compare with step 0 and with stock
   (415 ms on the same rig). Expect ours-direct close to stock.

## 3. Overlays and UI over the picture
- MENU -> picture panel over the live input: panel visible over HDMI, picture keeps running underneath
  (`hdmi_ring` stays `on`). Watch for flicker or a stutter of the panel animation: every commit that carries the
  ring plane re-runs the afbd plane update including a wait for VIDEO_READY (see Risks). Saturation 0 / 100,
  hue 0 / 100, sharpness 100 in the panel: in direct mode these now go to the firmware controls
  (V4L2_CID_SATURATION/HUE/SHARPNESS; saturation 50 = driver preset 60). Note whether they change the picture
  (unverified that firmware PQ reaches the ring path).
- Volume OSD, a toast (`cmd notification post`), HOME and back into HDMI: HOME -> video plane off (`off`),
  launcher normal; back -> `on` again.

- V8 regression: YouTube full screen with no UI over it (the only layer on video-0) now also gets the transparent
  primary; video must stay DEVICE and visible (not covered black).

## 4. Signal and geometry changes
- **Re-detection is not loss (apk rev 2):** after each ring enable the firmware re-detects (hdmirx "in none of the
  firmware's mode records -- no lock", QUERY_DV_TIMINGS -ERANGE/-ENOLCK). The app now re-asks 1 s later and keeps the
  ring buffer: no "no signal", no `off`/`on` in logcat, no new descriptor publication. Leave HDMI on 2 min: exactly
  one `direct: ring ... posted`. Only -ENOLINK with no frames for 1.5 s (`direct: no signal`) or a new size turns the
  plane off.
- Unplug HDMI: within ~1 s the "HDMI: no signal" text on black (the frozen frame must NOT stay visible),
  `hdmi_ring` = `off` (blank buffer). Plug back: picture returns, `on`, a new hdmirx `release:` line.
- PC to 1280x720@60: logcat `direct: ring WxH ...` with the ring size the driver reports (on this 1080p panel
  probably 1280x720 or 1920x1080 if the firmware scales into the ring - write down which), plane off/on, a
  `republishing the VidDec descriptor` line. Picture must fill the screen undistorted. This is the unmeasured case
  of the driver's comment ("that the composition really follows is inferred ... not yet measured on the wall"):
  if 720p shows small/top-left or sheared, note it - the 1:1 constraint is at work.
- Watch for a loop (ring posted again and again with alternating sizes): that would mean the republication makes
  the firmware report another ring geometry. Stop with `setprop persist.sys.hy450.hdmi.direct 0` + restart HDMI.
- Also 1366x768 or 1600x900 if the PC offers it (non-128-aligned widths: exercises the composer's pitch override).

## 5. TV input path
Inputs menu -> HDMI (TvInputService session surface): same checks as 2 (picture, `on`, latency optional).

## 6. Fallback
- `adb shell setprop vendor.hwc.use_overlay_planes 0`, restart HDMI: logcat `the composer reports the ring layer
  'refused' - GPU path instead`, picture via the GPU path as before (one short garbage/green frame possible
  before the fallback). Back to 1.
- `adb shell setprop persist.sys.hy450.hdmi.direct 0`, restart HDMI: old GPU path, `hdmi_ring` = `off`. Then
  YouTube: V8 still works (video on the plane, `V8:` line, colour) - the composer now sets hdmi-ring=0 on it.
- YouTube after a direct HDMI session (no reboot): colour and picture correct.

## 7. Back
`bash hd-live.sh off` (uninstalls the app update, unmounts, same restart order), or just reboot (bind mount and
setprops are gone; the app update in /data would stay - `pm uninstall-system-updates org.hy450.hdmi`).

## Results to bring back
logcat HY450Hdmi/drmhwc, dmesg afbd/hdmirx lines, `dumpsys SurfaceFlinger` HWC section, both latency result files
(device-audit/hdmi-latency-*.txt), the 720p observation, CPU of surfaceflinger/composer/app.

## Risks / unverified (offline)
- Not run anywhere: composer and app only compiled. The Arm gralloc NV16 allocation path was read, not run
  (consumers DPU+GPU -> DPU dropped for NV16 -> linear, 128-byte stride, CMA via 0010 because of HW_COMPOSER).
- Each atomic commit with the ring plane re-runs the full afbd video update (the driver's flip fast path excludes
  ring mode): register rewrite + a wait for VIDEO_READY (up to one vsync) inside the commit. UI over HDMI may
  stutter or flicker; with a still UI there are no commits. Fix if seen: a small afbd fast path (ring already
  followed, same fb geometry -> return), kernel side.
- If the plane cannot take the layer (CMA full -> system heap -> import fails, PIP smaller than the ring, three
  layers that do not fit), the layer is reported `refused` and the app falls back; until then the GPU may compose
  the NV16 stand-in once (garbage/green frame).
- 720p and other non-panel sources on the 1080p panel: driver accepts SRC smaller than CRTC (upscale), but whether
  the firmware's composition scales it to the panel is not measured.
- SELinux is permissive on our build: the app (system) reads the vendor property `vendor.hwc.hdmi_ring` and the
  composer sets it; under enforcing both need policy.
- The app's JNI library is now a platform build (no sdk_version) to use <system/window.h>; all linked libraries
  are public NDK libraries and the C++ runtime is static, so the app namespace can load it.
