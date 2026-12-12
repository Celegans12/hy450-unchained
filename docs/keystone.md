# Keystone for our Android 17 (design + code 2026-12-07, for build 2)

State: **code written and checked offline, not yet built into an image, not run on the device.**
Manual 4-corner keystone + auto keystone from the accelerometer. Stock facts it builds on:
[reverse-engineering.md](reverse-engineering.md) "Keystone / projection" and "Vendor apps",
[firmware-deep-dive.md](firmware-deep-dive.md), [own-os.md](own-os.md) "Keystone for Android 17: design note".

## Design
### Where the warp runs: SurfaceFlinger's GPU composition (RenderEngine), one pass [C source]
- Stock did the warp inside SurfaceFlinger too (`libkeystone.so`, GLES, a 64x64 bilinear mesh). Ours is a true
  **projective homography** (straight lines stay straight, a circle on a tilted wall comes back round).
- **SurfaceFlinger forces GPU (client) composition for the internal display only while some inset is non-zero**
  (`refreshArgs.forcedClientCompositionLayerStacks`, the same path as "Disable HW overlays"). With all insets 0
  nothing changes: on the Mali image app layers stay on the display planes (drm_hwcomposer generic backend,
  next-build item for device composition), on Panfrost the client backend works as before.
- **RenderEngine (SkiaGL)** gets the 3x3 matrix in `DisplaySettings` and concatenates it as the outermost canvas
  transform, so every layer is drawn straight into the keystone quad: **no offscreen copy, no extra full-screen
  pass, each layer sampled once** (better than warping a finished frame: one resample instead of two).
  Outside the quad stays black (the target is cleared). The quad's outline is anti-aliased by four 2 px black
  strips (convex AA paths) drawn after the layers; per-layer AA was rejected because it shows seams between
  neighbouring layers.
- Rejected: a warp pass in drm_hwcomposer (it has no GPU context; it would need its own EGL renderer and a
  second buffer copy per frame, and the generic backend would still need to force client composition);
  the AFBD display has no warp/scaler-mesh hardware [C, kernel driver]. The MIPS display.bin has none either.
- Screenshots and screen recordings do **not** contain the warp (they use their own outputs without the
  keystone state) - correct for screenshots; note it when judging the warp from a `screencap`.
- Not covered: anything that bypasses SurfaceFlinger composition. Today nothing does (HDMI-in is GL in the app,
  video is a normal buffer layer); a future HDMI-in on the AFBD video plane would need its own warp.
- Video on Mali under forced GPU composition is known to work: before device composition (2026-12-06) the Mali
  image composed everything on the GPU and YouTube 1080p played.

### Interface and storage (stock semantics kept)
- **Transaction 1050** on `SurfaceFlinger` (interface token `android.ui.ISurfaceComposer`), exactly the stock
  layout: 8 floats, per-corner insets as fractions of width/height pointing into the picture, order
  **LBx, LBy, LTx, LTy, RTx, RTy, RBx, RBy**; all 0 = off. **1051** reads them back. Caller must be the system uid
  or hold HARDWARE_TEST (shell/root work: `service call SurfaceFlinger 1050 f ... x8`).
- Limits (SurfaceFlinger rejects outside them): each inset 0..0.45, two insets on one edge <= 0.9, quad convex.
- **Persistence:** `persist.display.keystone_{lb,lt,rt,rb}{x,y}` in **thousandths** (the stock property names
  and units). SurfaceFlinger reads them at boot (in `init()`); the app writes them (on leaving the screen).
  SurfaceFlinger does not write properties (stock did; that would need a SurfaceFlinger SELinux rule).
- App options, also `persist.display.keystone_*`: `auto` (0/1), `zero` (level pitch, degrees), `offset` (pitch
  trim, degrees, stock `keystone_offset`), `throw` (throw ratio, default 0.618 from stock DU_LR_V 38.97 deg),
  `shift` (lens shift in half heights, stock HOSTPER, default 0), `axes` (accelerometer axis map, default
  `+y,+x,+z` = forward,side,up), `iio` (force the IIO directory).

### UI (remote, TV style) - app `HY450Keystone` (org.hy450.keystone)
- Launcher tile "Keystone" (also `am start -a org.hy450.keystone.ADJUST`). Full-screen 16x9 grid + circle; the
  warp applies to it live, so the user squares the grid against the wall/screen edges.
- Keys (all on the HY450 remote): **OK** next mode (Trapezoid -> top-left -> top-right -> bottom-right ->
  bottom-left), **hold OK** reset; **arrows** adjust (Trapezoid: UP narrows the top, DOWN the bottom, LEFT/RIGHT
  shorten the left/right edge, the opposite arrow undoes first; corner modes move the highlighted corner the way
  the arrow points); **MENU** auto on/off, **hold MENU** calibrate level; **BACK** save and leave.
  Step 1/1000 per press, 4 while held, 8 after ~1 s (stock: 1 -> 8).
- Runs as the system uid (platform certificate, `system_ext` priv-app, persistent: started at boot and kept
  alive, so auto keystone needs no boot receiver or foreground service). Cost: one small resident process.

### Auto keystone
- Sensor: board accelerometer STK8BA5x on twi1 0x18, mainline `stk8ba50` IIO driver (`sensortek,stk8ba58` in our
  DTS) - polled from `/sys/bus/iio/devices/iio:device*/in_accel_{x,y,z}_raw` 4x per second (no sensors HAL
  needed; Android lists no sensors on this build). Paused while the screen is off.
- Pitch = atan2(fwd, sqrt(side^2 + up^2)) - zero + offset (the stock formula atan(y/sqrt(x^2+z^2)), with the axis
  map made explicit), low-pass filtered, 0.5 deg dead band, +-40 deg clamp; applied after ~1 s of stillness and
  only if it moved >= 0.3 deg (no hunting while carrying the projector).
- Geometry (`TiltModel.java`, from the pinhole model, no vendor code): lens rays (u*a, v*b + c, 1) with
  a = 1/(2*throw), b = a*9/16, c = shift*b, rotated by the pitch onto a vertical wall -> trapezoid; the correction
  is the largest 16:9 rectangle standing on the trapezoid's narrow edge, centred; its corners mapped back onto
  the panel give the insets. Pitch only (like stock): roll does not cause keystone, yaw is invisible to an
  accelerometer (use the manual corners for sideways placement).
- Auto + manual add up (manual = trim on top of auto, stock behaviour with `persist.sys.zoom.value`).
- **Open (needs the device):** the axis map and sign. Flat reading 2026-12-06: x=-13 y=-43 z=984 (z up). The
  stock formula uses y as the forward axis; whether raising the front makes y go up or down, and the real
  throw ratio, are measured in test step 4 below.

## Code
| What | Where |
|---|---|
| RenderEngine: `DisplaySettings.keystoneEnabled/keystoneMatrix`, canvas concat, AA edge strips | `mods/android-hy450/patches/0020-renderengine-keystone-warp.patch` (frameworks/native) |
| SurfaceFlinger: 1050/1051, boot properties, force client composition; CompositionEngine: insets per output, homography | `mods/android-hy450/patches/0021-surfaceflinger-keystone-transaction-1050.patch` (frameworks/native) |
| App: UI, SurfaceFlinger client, auto keystone, tilt model | `mods/android-hy450/device/magcubic/hy450/keystone/` (`Android.bp` module `HY450Keystone`) |
| Host test (tilt model) + compile check | `keystone/tests/TiltModelTest.java`, `keystone/tools/run_host_tests.sh` |
| Live test helper | `keystone/tools/keystone-live.sh` (+ `ks_atrace.awk`) |
| SELinux draft for the enforcing step | `keystone/sepolicy/README.md` |

### Checks done offline (2026-12-07) [C]
- `git apply --check` of 0020 + 0021 on `~/aosp17/frameworks/native` (26Q2 tree): clean, tree left untouched.
- Syntax-only compile of all four patched sources (SkiaRenderEngine.cpp, Output.cpp, OutputCompositionState.cpp,
  SurfaceFlinger.cpp) with **the exact clang flags of the aosp_hy450_tv_mali build** (read from out/soong
  ninja, clang VFS overlay for the patched headers): 0 errors (caught and fixed one -Wsign-conversion -Werror).
- Homography (standalone g++): corners map exactly onto the requested quad, all-zero and crossed quads rejected.
- Tilt model (host Java): for pitch -30..+30 deg and lens shift 0/0.5/1, the corrected quad lands on the wall as a
  centred, axis-aligned 16:9 rectangle (error < 1e-9); pitch from (0.174, 0, 0.985) g = 10.00 deg.
- App sources compile with javac (JDK 21) against the built Android 17 `framework.jar`, no warnings.
- Not done: a full AOSP build of `surfaceflinger`/`HY450Keystone`, anything on the device.

## Integration (lead) - exact lines
- `re/newos/161_install_hy450_tree.sh`, `REPO` map: add `[0020]=frameworks/native [0021]=frameworks/native`.
- `device.mk`, the `PRODUCT_PACKAGES += ... HY450Hdmi ... HY450Focus` block: add `HY450Keystone \`.
- `device.mk` (optional defaults; omit to start with auto off and stock FOV):
  `PRODUCT_SYSTEM_PROPERTIES += persist.display.keystone_auto=0` (switch to 1 once the axis map is measured).
- `BoardConfig.mk`: nothing now (SELinux permissive). For enforcing: `SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS +=
  device/magcubic/hy450/keystone/sepolicy` after the draft is turned into files.
- `init.hy450.rc`: nothing.
- Rebuild after `161`: `m surfaceflinger HY450Keystone` is enough for the live test (both GPU images use the same
  SurfaceFlinger; `librenderengine`/`libcompositionengine` are static in `/system/bin/surfaceflinger`).

## Test plan (live, over ADB, no image write)
Helper: `keystone/tools/keystone-live.sh` (ADB=... for the target).
1. **Swap SurfaceFlinger:** `keystone-live.sh install-sf out/target/product/hy450m/system/bin/surfaceflinger`
   (bind mount from /data/local/tmp + `stop; start`; reboot or `restore-sf` undoes it). Check `logcat -s
   SurfaceFlinger` for no `keystone:` warnings. App (optional for 2-3): `adb install -r .../HY450Keystone.apk`
   (platform-signed, so the system shared uid is accepted; persistent/priv-app only take effect from the image).
2. **Correctness:** `keystone-live.sh set 0 0 0.1 0 0.1 0 0 0` -> the top edge is 10 % narrower on each side,
   bottom unchanged, grid lines straight; `set 0.05 0.05 0.05 0.05 0.05 0.05 0.05 0.05` -> centred, 90 % size;
   one corner (`set 0 0 0.1 0.1 0 0 0 0`) -> only top-left moves. Measure on the wall with a tape: the corner
   moves by inset x 1920/1080 panel pixels' worth. Slanted edges must look smooth (AA strips). `get` returns the
   values; `comp` shows CLIENT composition while on; `off` -> DEVICE again (Mali). Invalid input
   (`set 0 0 0.5 0 0.5 0 0 0`) -> refused, picture unchanged. Persistence: `setprop persist.display.keystone_ltx
   100; setprop persist.display.keystone_rtx 100; stop; start` -> the warp is back after the restart.
   With the app: `pattern`, then every key from the UI list above; BACK, `stop; start`, warp still there.
3. **Cost:** `keystone-live.sh perf 15` with keystone off (Mali: few or no drawLayersInternal slices) and with
   `set 0 0 0.1 0 0.1 0 0 0`, scrolling Settings with the DPAD, then again during YouTube 1080p. Report
   drawLayersInternal mean/p90 and SurfaceFlinger composite; plus the Settings DPAD benchmark (janky %, as in
   own-os-performance.md) on/off, and YouTube "stats for nerds" dropped frames on/off. Expectation [I]: on the
   order of the plain client composition we had before device composition (h713-warp's GPU warp: 1.8 ms/frame).
4. **Auto keystone:** `keystone-live.sh accel 5` flat, then with the **front raised** (a book under the front
   feet), then with the **right side raised**. Forward axis = the one that changes with the front raised; its
   sign is + if it increases. `setprop persist.display.keystone_axes +y,+x,+z` (adjust). Throw ratio: distance
   lens-wall / picture width -> `setprop persist.display.keystone_throw <value>`. Then in the app: MENU (auto
   on), level the projector, hold MENU (calibrate), raise the front ~10 deg: after ~1 s the top narrows and the
   picture edges come out vertical and parallel (measure the top and bottom widths); lower it back -> returns to
   none. Wrong direction = sign of the forward axis is wrong.
5. **Regression:** keystone off -> composition DEVICE and benchmark as before; HDMI app picture OK with keystone
   on; standby/wake with keystone on (the client target is the same buffer path).

## Next
- Measure the axis map and throw ratio (test step 4), then set the defaults in device.mk.
- Remote shortcut to the keystone screen (e.g. long press of a focus key in HY450Focus) - small follow-up.
- SELinux rules when enforcing is switched on (draft in `keystone/sepolicy/`).
- Projection mode (2026-12-12, [projection.md](projection.md)): the Projection panel lives in this app (ProjectionActivity) and remaps the manual corners on a mode change.
