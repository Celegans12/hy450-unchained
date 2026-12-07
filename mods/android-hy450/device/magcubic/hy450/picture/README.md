# HY450 picture modes and picture controls (build 2)

Background, the stock-vs-ours map and the gaps: [wiki/picture-quality.md](../../../../../../wiki/picture-quality.md).

## How it works

```
HY450Picture (settings panel, system uid)          HY450Hdmi (while it shows the input)
  | SharedPreferences: mode + values per             | sets sys.hy450.pq.source=hdmi (ui when it stops)
  | (source, mode), stock presets as defaults        | reads sys./persist.sys.hy450.pq.hdmiv:
  v                                                  |   saturation + hue -> RGB matrix in its shader
 sys.hy450.pq.<ui|hdmi>          (live)           |   sharpness       -> unsharp mask in its shader
 persist.sys.hy450.pq.<ui|hdmi>  (1.5 s later)    |   TNR/SNR/DCI/black ext -> V4L2 controls on the receiver
 persist.sys.hy450.pq.enable     (kill switch)    v
  v
drm_hwcomposer (patch 0030, hy450/Hy450Picture.cpp): a thread waits for any property change, picks the curve
of the shown source, asks SurfaceFlinger for a refresh; the next commit carries it as the CRTC's GAMMA_LUT.
  v
kernel sun50i-h713-afbd: 3 x 1024 x 12-bit gamma banks at the LVDS output (after the planes are mixed).
```

Everything on the panel goes through that last stage: launcher, apps, video, and HDMI-in (which our HY450Hdmi
draws with GLES on an ordinary layer). The curve carries gamma (vendor levels 1.8/2.0/2.1/2.2/2.4), colour
temperature / white balance (gains and offsets per channel), brightness (black level) and contrast (gain).
Exact black always stays black, so the keystone border and letterbox bars never turn grey on the wall.
Nothing set = identity, exactly as today; a malformed value is ignored with a log line.

Picture modes per source: Android: Standard, Vivid, Cinema, Game, User; HDMI: the same plus Computer. Every
(source, mode) keeps its own values, starting from the stock `pq_picturemode.ini` presets (`[HDMI1]` rows).

## Files

| Path | What |
|---|---|
| `Android.bp`, `app/` | `HY450Picture`: the panel (`PictureActivity`), settings + properties (`PictureStore`), presets and spec strings (`PictureModel`, no Android deps) |
| `hwc/Hy450Picture.{h,cpp}` | source of the drm_hwcomposer module (property watcher, curve parser, LUT builder) |
| `../../../../patches/0030-drm_hwcomposer-hy450-picture-lut.patch` | the module + its hook in `DrmAtomicStateManager::SetGammaIfNeeded` and `DrmHwc::FinalizeDisplayBinding`; regenerate with `tools/make_hwc_patch.py` |
| `integration/0001-HY450Hdmi-picture-controls.patch` | HY450Hdmi: source flag, shader controls, V4L2 switches, MENU opens the panel (a patch, because the HDMI app is shared) |
| `sepolicy/` | `hy450_pq_prop`: declared system-side (`system_ext/public`, `system_restricted_prop`), set by the two apps (`system_ext/private`, + `property_contexts`), read by the composer (top dir = vendor policy) |
| `tests/run_host_test.sh` | host tests: LUT arithmetic (g++) and the presets/spec strings (javac) |

## Checks done (2026-12-07, offline)

- `tests/run_host_test.sh`: both pass (identity at neutral, monotonic at extremes, black pinned, presets).
- `git apply --check` of 0030 on `~/aosp17/external/drm_hwcomposer` (with 0002 applied): OK. Tree untouched.
- `git apply --check` of `integration/0001` in `device/magcubic/hy450/apps`: OK.
- Syntax compile with the AOSP clang and bionic headers: `Hy450Picture.cpp` (Android mode), patched `hdmi_jni.cpp`: clean.
- `javac` of the app against `prebuilts/sdk/current/module-lib/android.jar` (+ a stub for the hidden
  `SystemProperties.set`, which `platform_apis: true` provides): clean.
- **Not done:** an AOSP build of the three modules, anything on the device.
- Build 2 (lead, 2026-12-07): built and verified with both app `set_prop` rules commented out (they broke the
  build, see below). Same day: properties renamed from `vendor.hy450.pq.*` / `persist.vendor.hy450.pq.*` to
  `sys.hy450.pq.*` / `persist.sys.hy450.pq.*` with a system_ext type; 0030 regenerated and checked on a scratch
  copy of drm_hwcomposer (old 0030 reverse-applied), HDMI patch checked by reverse- and forward-apply on a copy of
  the patched app, host tests pass. Policy compile not yet run (lead: `m selinux_policy`).

## Integration (the lead)

1. `re/newos/161_install_hy450_tree.sh`, REPO map: add `[0030]=external/drm_hwcomposer`.
2. Apply the HDMI patch once (from `mods/android-hy450/device/magcubic/hy450/apps`):
   `git apply ../picture/integration/0001-HY450Hdmi-picture-controls.patch`
3. `device.mk`: `PRODUCT_PACKAGES += HY450Picture`
4. `BoardConfig.mk`: `BOARD_SEPOLICY_DIRS += $(DEVICE_PATH)/picture/sepolicy` (vendor: the composer reads) and
   `SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += $(DEVICE_PATH)/picture/sepolicy/system_ext/public`,
   `SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/picture/sepolicy/system_ext/private`.
   Why system-side: `system/sepolicy` `private/property.te` forbids any coredomain (our system apps) from setting a
   vendor property; a `system_restricted_prop` may be set only by coredomain and read by vendor.
5. Nothing in `init.hy450.rc` (persist properties are restored by init; the source flag starts empty = ui).

## Live test plan (ADB, no full image)

Build only the three modules after steps 1-2: `m android.hardware.composer.hwc3-service.drm HY450Picture HY450Hdmi`.

**A. Swap in the composer (bind mount, gone at reboot).**
```
adb root
adb push $ANDROID_PRODUCT_OUT/vendor/bin/hw/android.hardware.composer.hwc3-service.drm /data/local/tmp/hwc3
B=/apex/com.android.hardware.graphics.composer/bin/hw/android.hardware.composer.hwc3-service.drm
adb shell "chmod 755 /data/local/tmp/hwc3 && chcon \$(stat -c %C $B) /data/local/tmp/hwc3 && mount --bind /data/local/tmp/hwc3 $B && setprop ctl.restart vendor.hwcomposer-3"
adb logcat -s drmhwc | grep -i hy450      # expect "hy450 picture: curve now ..." after each setprop below
```
(If `$ANDROID_PRODUCT_OUT/vendor/bin/hw/...` is not produced because the binary only goes into the APEX, take it
from `$ANDROID_PRODUCT_OUT/symbols/apex/com.android.hardware.graphics.composer/bin/hw/` or the APEX intermediates.)

**B. The curve by hand, on the launcher (the key measurement: does the gamma stage cover the UI plane?).**
| Command | Expect on the wall |
|---|---|
| `adb shell setprop sys.hy450.pq.ui "1 3 512 512 300 512 512 512 50 50"` | the whole UI turns clearly yellow (blue at 59 %), within ~0.1 s, also on a still screen |
| `... "1 4 512 512 512 512 512 512 50 50"` | mid-tones darker (gamma 2.4), white and black unchanged |
| `... "1 0 512 512 512 512 512 512 50 50"` | mid-tones lighter (1.8) |
| `... "1 3 512 512 512 512 512 512 100 50"` | dark greys lifted; **the area outside a keystoned picture stays black** |
| `... "1 3 512 512 512 512 512 512 50 0"` | everything at half level |
| `adb shell setprop sys.hy450.pq.ui ""` | back to normal |
If the yellow test changes nothing: the stage does not reach the UI plane (or the commit was refused) -> send
`dmesg | grep -i -E "gamma|afbd"` and the logcat lines; the fallback is a kernel-side look at where `0x051C00E8`
sits for the RGB channel.
Also: `top -m 5` with a still launcher: the composer must stay near 0 % (the watcher sleeps until a property changes).

**C. The panel.** `adb install -r $ANDROID_PRODUCT_OUT/system_ext/app/HY450Picture/HY450Picture.apk`, then
`adb shell am start -a org.hy450.picture.PICTURE_SETTINGS`. Check: the panel sits on the right over the launcher;
up/down/left/right work on the remote; each step shows on the wall at once; `adb shell getprop | grep hy450.pq`
shows the live value while moving and, after BACK, `persist.sys.hy450.pq.ui` with the live one empty. Mode
switch Standard -> Cinema: slightly warmer and lower contrast; Vivid: cooler. Colour temperature "User" shows six
white balance rows. "Reset this mode" restores the preset. "Picture processing: Off" -> identity at once.
Reboot: the saved curve is back by the time the launcher shows (boot animation is still identity).

**D. HDMI.** `adb install -r .../HY450Hdmi.apk` (patched), start HDMI with a source. `getprop sys.hy450.pq.source`
= `hdmi`; MENU opens the panel on "HDMI input (on screen)". Saturation 0 -> grey picture; 100 -> strong colour;
hue 0/100 -> red/green shift; sharpness 100 -> visible edge enhancement, 0 -> softer. GPU cost of sharpness on
Mali: compare the `HY450Hdmi: N frames` log cadence (600 frames every 10 s at 60 Hz) at sharpness 50 and 100.
NR/dynamic contrast/black extension Off<->High on noisy or dark material: **note whether anything changes** - it
tells whether the firmware's switches act on the capture ring our GLES path reads (unknown). Leave HDMI: source
back to `ui`, the Android curve returns.

**Rollback:** `adb shell umount $B; adb shell setprop ctl.restart vendor.hwcomposer-3`;
`adb uninstall org.hy450.picture`; `adb shell setprop persist.sys.hy450.pq.ui ""` (and `.hdmi`, `.hdmiv`).
