# HY450 audio (build 2)

What stock does and why this folder looks the way it does: [wiki/audio.md](../../../../../../wiki/audio.md).
Live test plan for the lead: [TEST-PLAN.md](TEST-PLAN.md).

## Files

| File | What | Goes to |
|---|---|---|
| `hy450_audio_mixer.sh` | Mixer defaults: speaker level and the route (codec or DSP bridge), cards found by name, falls back to the codec route if the DSP card is missing or not running | `/vendor/bin/hy450_audio_mixer.sh` |
| `init.hy450.audio.rc` | Runs the script at boot and again when `persist.vendor.audio.hy450.{route,speaker_level}` change | `/vendor/etc/init/init.hy450.audio.rc` |
| `src/hy450_output_eq.{h,cpp}` | Stock's sound modes (7-band EQ presets Standard/Music/Movie/News/User), plain C++ | copied into the HAL by patch 0052 |
| `src/Hy450OutputProcessor.{h,cpp}` | Android glue: properties, PCM formats | copied into the HAL by patch 0052 |
| `test/eq_test.cpp` | Host test of the EQ (build line in the file) | not shipped |
| `../../../../patches/0050-*.patch` | HAL: report the position really played (A/V sync) | `device/brcm/rpi5` |
| `../../../../patches/0051-*.patch` | HAL: pick the card by ALSA id, with a fallback list | `device/brcm/rpi5` |
| `../../../../patches/0052-*.patch` | HAL: sound modes on the primary output (bypass by default) | `device/brcm/rpi5` |

The patch copies of `src/` must stay identical to `src/`: after changing `src/`, regenerate 0052.

## Checks done (2026-12-07, no device)

- `git apply --check` of 0050, 0051, 0052 on `~/aosp17/device/brcm/rpi5` (HEAD 9d096cd), each alone and stacked
  in a throwaway copy: all OK. The real tree was not touched (`git status` empty).
- Syntax-only compile of every changed HAL file (`StreamAlsaMonoPipe.cpp`, `StreamPrimary.cpp`,
  `ModulePrimary.cpp`, `Hy450OutputProcessor.cpp`, `hy450_output_eq.cpp`) with the module's own include flags from
  the build's ninja file and the build's clang (r584948b), `-Wall -Wextra -Werror -Wthread-safety`: clean. Not a
  real build (the global Soong flags were approximated), so the build is the final check.
- Host test of the EQ (`g++ -O2 -Wall -Wextra -Werror -Wshadow`): all checks pass; bit-exact bypass in Standard,
  no response above 0 dB in any mode, int16/float/S32/S24 paths agree, ~0.25 % of one x86 core for 7 bands stereo.
- `sh -n` of the mixer script.

## Integration list for the lead (shared files I did not edit)

1. `re/newos/161_install_hy450_tree.sh`, the `REPO` map: add
   `[0050]=device/brcm/rpi5 [0051]=device/brcm/rpi5 [0052]=device/brcm/rpi5`.
2. `device.mk`, next to the audio block:
   ```make
   # Audio mixer defaults and route (audio/README.md, wiki/audio.md)
   PRODUCT_COPY_FILES += \
       $(DEVICE_PATH)/audio/hy450_audio_mixer.sh:$(TARGET_COPY_OUT_VENDOR)/bin/hy450_audio_mixer.sh \
       $(DEVICE_PATH)/audio/init.hy450.audio.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.hy450.audio.rc
   PRODUCT_VENDOR_PROPERTIES += \
       persist.vendor.audio.hy450.route=codec \
       persist.vendor.audio.hy450.speaker_level=4 \
       persist.vendor.audio.hy450.sound_mode=standard
   ```
   and change `persist.vendor.audio.device=dac` to `persist.vendor.audio.device=card:hy310hdmi,dac` **only if**
   test B (bridge) passes; then also `route=bridge`. With 0051 applied, `dac` alone still behaves as before.
3. `ramdisk/init.hy450.rc`: delete the two `tinymix -D 0 "Line Out Playback ..."` lines under
   `on property:sys.boot_completed=1` (the script does them, with the level from the property). Keep the comment
   about the level or point it at wiki/audio.md.
4. Optional, after test A: `ro.vendor.audio.output_delay_ms=<n>` if a fixed delay after ALSA is measured (0 today).
5. Wiki files I may not edit: `wiki/README.md` page table gets a row
   `| [audio.md](audio.md) | Stock's audio chain (MSP DSP, sound modes, lip-sync), our mixer/route/EQ/A-V sync work for build 2 |`;
   `wiki/own-os-next-build.md` B5 -> "prepared (audio/README.md), live tests A-E open".
6. SELinux (enforcing list, not needed while permissive): the script runs in `su` like the old tinymix lines; the
   HAL reads `persist.vendor.audio.hy450.*` (vendor_audio_prop-style names, readable by hal_audio).
