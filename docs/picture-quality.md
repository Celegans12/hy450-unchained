# Picture modes and picture quality (PQ) on our Android 17

Build 2 item, worked out offline on 2026-12-07 (nothing built or run yet). Code and live test plan:
`mods/android-hy450/device/magcubic/hy450/picture/README.md`. Labels as in README.md: [C] code/measurement,
[I] inference, [S] external source.

## Summary
- **What we use:** the AFBD CRTC's colour stage (3 x 1024 x 12-bit gamma banks at the LVDS output, after the planes
  are mixed; KMS `GAMMA_LUT`, size 1024) [C kernel `sun50i-h713-afbd.c`]. It reaches the Android UI, video and our
  GLES-drawn HDMI alike [I: the stage sits after the mixer; **first device test, B in the README, confirms it**].
  drm_hwcomposer builds that LUT from properties (patch 0030); a TV-style panel app (HY450Picture) writes them.
- **Reachable now:** picture modes, gamma level, colour temperature / white balance (gain + offset per channel),
  brightness, contrast for every source; saturation, hue, sharpness for HDMI-in (in HY450Hdmi's shader); the
  firmware's TNR/SNR/dynamic contrast/black extension switches for HDMI (V4L2 controls; effect on our path unknown).
- **Not reachable without new work:** saturation/hue/sharpness/NR for the Android UI and decoded video; the
  firmware's picture engine for HDMI as stock uses it; colour management; lamp level.
- **Kernel:** no kernel patch needed for this step, so `mods/mainline-hy450/patches-pq/` was not created.

## Stock: how each control reaches the picture [C unless marked]
Path: MOS DisplaySettingsActivity -> `ITvServer` HIDL (tvserver, root) `setPQValue(type, value)` /
`setPictureModeByName` -> `libtvpq.so` (PQControl) -> either an RPC into the MIPS "TV303" display firmware over
`cpu_comm` (`THal_Vp_Set*`) or, on stock's default "direct" path, register writes through
`/sys/class/sunxi_dump/write` (PQNonLinearCurve) [S upstream docs/subsystems/pq.md, 2026-11]. Sources:
re/vendor/REPORT.md, re/guard2/REPORT.md, re/display/REPORT.md, upstream `docs/subsystems/pq.md`, `docs/tools/h713-tv.md`.

| Control (setPQValue type) | Stock path | Hardware | Upstream mainline interface | Ours (build 2) |
|---|---|---|---|---|
| Picture mode (setPictureModeByName) | libtvpq: preset row of pq_picturemode.ini + `THal_Vp_SetPictureMode` | firmware PQ block | V4L2 `Picture Mode` menu on the HDMI receiver (14 firmware modes) + `h713-tv ctl preset` | our modes per source, stock presets as defaults |
| Brightness (1) | RPC `SetBrightness` | PQ block `0x05001234[15:0]` (video path) | `V4L2_CID_BRIGHTNESS` on `/dev/videoN` (hdmirx) | CRTC LUT: black level |
| Contrast (2) | RPC `SetContrast` | `0x05001234[31:16]` | `V4L2_CID_CONTRAST` | CRTC LUT: gain from black |
| Saturation (3) | RPC `SetSaturation` | `0x05001238[15:0]` + chroma gain `0x05140508` | `V4L2_CID_SATURATION` | HDMI: shader matrix; UI: gap |
| Hue (4) | RPC `SetHue` | `0x05001238[31:16]` | `V4L2_CID_HUE` | HDMI: shader matrix; UI: gap |
| Sharpness (5) | RPC `SetSharpness` | `0x05001228` peaking | `V4L2_CID_SHARPNESS` | HDMI: shader unsharp mask; UI: gap |
| Backlight (6), dynamic backlight (13) | RPC `SetBacklightLevel` | MIPS PWM | V4L2 controls exist, lamp does not follow | not offered (lamp not dimmable, see hardware.md) |
| TNR (7), SNR (8), DCI (9), black ext (10) | RPC `SetTNR/SNR/DCI/BlackExtension` | firmware PQ objects | V4L2 vendor controls `V4L2_CID_USER_BASE+0x1230+0..3` | HDMI: sent as V4L2 controls, effect on our path unknown |
| Gamma (11), 0..4 = 1.8..2.4 | libhaldisplay `WriteGammaLUTByColor`: `pow(raw/end, F/2.2)` on the board's TSE curve | DE2 gamma banks `0x05208000/8800/9000`, ctrl `0x051C00E8` | KMS `GAMMA_LUT` on the AFBD CRTC; `h713-tv ctl set gamma` | CRTC LUT (same exponents over a straight base) |
| Colour temperature (12) | picks TSE curve slot (normal/cool/warm) + pq_colortemp.ini gains | gamma banks; WB `0x051C00D4..E0` | `h713-tv` `colour_temperature`, `wb ...` (RPC `THal_Vp_SetWhiteBalance` via cpu_comm memory) | CRTC LUT gains/offsets (own presets) |
| White balance (factorySetWBValue) | `THal_Vp_SetWhiteBalance`, saved to /Reserve0/pq_colortemp.ini | `0x051C00D4..E0` | `h713-tv ctl wb` | "User" colour temperature: 3 gains + 3 offsets in the LUT |
| Colour management (factory) | `THal_Vp_SetColorManagement` | `0x05140300..440` | `ctl set cm_*`; **no visible effect on the HY310** [S] | not offered |
| Test pattern (15, 16), overscan (18), PC mode (20), aspect (21) | tvserver | firmware | zoom/aspect via plane properties | out of scope |

**Which content the stock controls touch [I]:** the firmware PQ block and the `0x0514xxxx` chroma/peaking blocks
sit in the video path (HDMI ring / video plane); upstream found the picture controls "never reached" RGB drawn on
the primary plane [S h713-tv.md, 23.09.2026]. Only the gamma banks and the white balance sit at the panel output.

## Why our HDMI does not get the firmware PQ
Our HY450Hdmi captures the receiver's ring through V4L2 and draws it with GLES into an Android layer (RGB, primary
plane via drm_hwcomposer). The firmware's brightness/contrast/saturation/hue/sharpness act on the video plane path,
not on the captured buffers [I, from upstream's observation above], so on our path the V4L2 picture controls would do
nothing. Hence: shader for saturation/hue/sharpness, CRTC LUT for the rest. If HDMI ever moves to the AFBD video
plane (an HWC overlay or sideband path, as upstream's `hdmi-ring` plane mode), the V4L2 controls become the right
tool and our settings can drive them instead of the shader.

## How stock stores the per-mode values, and what we reuse
- `/vendor/etc/tvconfig/pq_picturemode.ini`: modes standard, cinema, vivid, game, energy_saving (+ computer, hdr on
  HDMI), one row per input section ([ATV] [DTV] [HDMI1..3] ...): brightness, contrast, saturation, hue, sharpness,
  tnr, snr, colour temperature, gamma level, dci, black extension, backlight, dynamic backlight. `custom` lives in
  `pqcontrol_custom_setting.xml`; `/data/vendor/tvconfig/` overrides are searched first; `tvpq.db` (SQLite, `tvin` =
  source type) is the factory-reset copy; `pq_colortemp.ini` (factory copy in /Reserve0) is flat (all gains 512)
  [C re/display/20_pqcfg.txt, firmware-deep-dive.md].
- **Reused:** the preset numbers of `[HDMI1]` (identical in every section) as our mode defaults
  (`PictureModel.defaults`). Stock's colour temperature did nothing visible (flat ini, TSE curves with equal end
  points on project 0x30 [S upstream HY310 test]) - our cool/warm gains are our own and need tuning on the wall.
- **Not reused:** `tvpq.db`, `pq_factory_extern.ini` curves, `pq_custom.TSE` (OSD-to-register curves of the firmware
  path), the colour manager tables. The TSE gamma curves (ProjectID_0x0030, normal/cool/warm) could become the
  LUT's base curve (upstream `h713-pq gamma --export-slots`); on the HY310 (same project) the TSE curve showed no
  visible difference from a straight one, so not now.
- **Feb vs July PQ database:** July's `database.TSE` is older and differs in the BlackExtension/COLDEP area
  (firmware-deep-dive.md). It only matters for the firmware's own video-path processing, which our Android does not
  use; irrelevant for build 2.

## Our design (decisions)
- **Properties as the interface** (`sys.hy450.pq.*`, `persist.sys.hy450.pq.*`, type `hy450_pq_prop` declared
  in system_ext public as a `system_restricted_prop`: only system domains set it, the vendor composer may read it).
  Renamed from `vendor.hy450.pq.*` on 2026-12-07: `system/sepolicy` `private/property.te` forbids any coredomain
  (our system apps) from setting a vendor property, which broke the build 2 sepolicy. The
  persisted values come back at boot without any app running; the system app writes, the vendor composer reads.
  A binder HAL was rejected for now: system app -> vendor HAL needs more Treble plumbing for ~10 numbers.
- **drm_hwcomposer owns GAMMA_LUT** (it is the DRM master; nobody else can commit). Without the colour pipeline it
  used to clear GAMMA_LUT on every commit; patch 0030 puts our LUT there instead. A watcher thread waits on the
  global property serial and requests a refresh, so a change shows on a still screen. Unchanged curve = same blob =
  no bank rewrite (the kernel only reprograms on `color_mgmt_changed`; a rewrite waits up to 40 ms for the frame
  counter, so one dropped frame per change at most [I]).
- **Exact black stays black** (LUT entry 0 = 0): the keystone warp's border and letterbox bars must not light up.
- **Per source:** `ui` and `hdmi` curves; HY450Hdmi flips `sys.hy450.pq.source` while it shows the input.
- **Live vs persisted:** a slider step writes the live property; the persisted one 1.5 s after the last step and on
  closing, so holding a key does not rewrite `/data/property` 30 times.
- **The CTM is left alone:** the AFBD stage refuses any off-diagonal CTM entry (`-EINVAL`, "this stage cannot mix
  channels") [C kernel]. That is also why saturation/hue cannot go into the CRTC. Side note for the lead
  (pre-existing, not ours): a SurfaceFlinger colour matrix that is not diagonal (accessibility colour correction,
  grayscale) would make drm_hwcomposer's commit fail when it maps it to `CTM` - worth a look if those settings are
  ever used.

## Gaps (new kernel/driver work)
| Gap | What it would take |
|---|---|
| Saturation, hue, sharpness for the UI and decoded video | a cross-channel colour stage after the mixer (none known on the RGB path) or GPU composition with a colour matrix (costs every frame on the Mali); or put video on the AFBD video plane where the firmware PQ works |
| Firmware PQ (sharpness, NR, DCI, black extension) for HDMI | HDMI on the video plane: HWC overlay / sideband support for the `hdmi-ring` plane mode (upstream kernel has it; drm_hwcomposer and the tv.input HAL do not) - the "HDMI-in" piece of own-os.md |
| Panel-measured gamma (TSE curves) | export the ProjectID_0x0030 curves at build time (h713-pq) into /vendor/etc and use them as the LUT base |
| Colour management | upstream measured no visible effect on the HY310; nothing to gain yet |
| Lamp level / dynamic backlight | not dimmable in software on this unit (hardware.md) |

## Open measurements (for the lead's live test, README sections B-D)
1. Does `GAMMA_LUT` change the UI plane on the wall (yellow test)? Everything depends on it.
2. Cost of a LUT change (frame drop) and of HDMI sharpness on the Mali (frame cadence).
3. Do the firmware's TNR/SNR/DCI/black-extension switches change our GLES HDMI picture at all?
4. Tune the cool/warm gains on the wall (currently ~8000 K / ~5500 K guesses).
