# Audio: stock's processing and our Android 17

Researched 2026-12-07 (offline, no device). Code, patches and the live test plan:
`mods/android-hy450/device/magcubic/hy450/audio/` (README.md, TEST-PLAN.md) and patches 0050-0052.
Labels: *[C]* confirmed by measurement or code, *[I]* inferred, *[S]* external source.

## Summary
- Stock's sound processing runs in an on-chip **Trident "MSP" audio DSP**, not in Android. At stock's defaults it
  is **flat**: sound mode Standard (all 7 bands 0 dB), PEQ off, DRC off, AVC off, surround off, lip-sync delay 0
  [C, audio_config.ini]. So "sounding like stock" is mostly about **level**, not EQ.
- **Level** is the big difference: stock drives the line out at 26/31 (-7.5 dB) with the volume done digitally in
  the DSP; we drive it at 4/31 (-40.5 dB) with Android's digital volume. Our loudest is 33 dB below stock's loudest
  [C, codec field and both configs]. Android's default volume curve is already close to stock's (table below).
- **HDMI-in sound and Android sound cannot both play today**: the codec's DAC takes either the DSP (HDMI) or the
  APB FIFO (Android), and nothing in our Android switches it [C, driver code; grep of our tree]. Stock mixes both
  inside the DSP; mainline's MSP driver can do the same through its "bridge" PCM (graph 0x89), measured upstream
  on a HY310 [S]. Route B in the test plan tries it live without a rebuild.
- **A/V sync of Android video** depends on the HAL's position report, which in the RPi HAL counts frames as played
  when they are handed over and then subtracts one whole buffer as a guess [C, code]. Patch 0050 counts the real
  position. Size of today's error: to be measured (test A).
- Stock's user features (sound modes, user EQ) are ported as a HAL-side EQ (patch 0052), off by default.

## Stock's chain [C unless marked]
```
Android AudioFlinger
 -> audio.primary.ares.so (HAL, libmspsound/libmspdriver/libmsp_util, tvserver for the source)
 -> ALSA "TridentALSA" (snd_alsa_trid.ko, /dev/trid_audio) -> AUDBRG input stream ring in DRAM
 -> MSP DSP graph "HDMI2PCM_MIXED_TO_SPEAKER" (path 0x89):
      HDMI I2S in -> SURRDEC -> SURRPOSTPRO -> MIXER2 <- DECODER3 (Android PCM)
      MIXER2 -> DRC1/2 -> TONECONTROL1 -> PEQST2 -> PEQST1 -> VOLUME1/2 -> DELAY1 -> I2SOUT1
 -> codec I2S window, "DAC Src Select" = I2S -> DAC -> line out ("Speaker Volume" 26) -> PA (PL2) -> speaker
```
Evidence: library symbols (`Sound_EQ_*`, `Sound_PEQ_*`, `Sound_DRC_*`, `SetAttr_SpkAvcOn`, `Sound_Surround_*`,
`Sound_BBE_*`, `Sound_SRS_HD4_*`, `MAPI_AUD_SetGEQMode`, `MAPI_AUD_CFG_SetDelayLineMode`, register access
`tdAudioDSPWriteRegWord`/`aud_dsp1_write_reg`) in `~/ota-work/tree/july/vendor/lib/{libmspsound,libmspdriver,
libmsp_util}.so`; HAL strings (`/dev/trid_audio`, `/oem/audio_config.ini`, `/vendor/etc/sound_preset.bin`,
`set_speaker_delay`, `connect_hdmiin_path`) in `audio.primary.ares.so`; graph and module order from the mainline
MSP driver's reverse engineering (`sun50i-h713-msp.c`, [S] the h713 mainline project, our copy in
`~/build/h713/mainline/build/linux-6.18.38-*/sound/soc/sunxi/`). "MSP" and "Trid" = the Micronas/Trident TV
sound processor family [I].
- **DSP firmware patch** `h713/msp-patch.bin` (2896 B, from our own eMMC dump): makes the DSP's ROM monitor run the
  graph (0x0001 = 0x0C19, 0x80FF = 1 once loaded). On our Android it loads: "Patch loaded: 724 pairs, 8 blocks",
  "MSP running: HDMI mixed with the bridge PCM (path 0x89)" [C, dmesg device-audit/android-20261207-freeze].
- **Preset** `sound_preset.bin` (60 KB, "TRID_AUDUXL"): module/path/mux graph plus data tables (`DATAGEQ_7Band_Setting`,
  `DATAPEQ_SETTING`, `DATAMeloD_BASS`, `BBE_HDSOUND_LOUDNESS`, `DELAY1_L/R`, `MONO_PEQ1/2_BAND1..5`) [C, strings].
  Whether the preset itself applies a speaker correction at init is not known [I: the upstream graph, which skips
  the preset's EQ data, measured HDMI at the expected level; frequency response never compared].
- **Effects libraries:** stock's `audio_effects.xml` lists only the AOSP set (bundle, reverb, visualizer, downmix,
  loudness enhancer, dynamics processing, pre-processing); its `postprocess` entries name effects that are not
  defined, so nothing is applied by default [C]. No vendor effect library.
- **Mixer:** `audio_mixer_paths.xml` path `media-speaker-apb`: `DAC Src Select` APB, `Headphone` On, `Speaker` On,
  `Speaker Volume` 26 [C]. The HAL switches `DAC Src Select` to I2S for the DSP path [I, from the graph].

### Stock settings (`/oem/audio_config.ini`, read first by the HAL; same presets in `/vendor/etc/tvconfig/`) [C]
| Setting | Stock default | Meaning |
|---|---|---|
| `audio_mode` | 0 = Standard | 7-band GEQ preset; Music 75,50,60,75,75,50,50; Movie 85,85,80,45,40,75,85; News 35,35,35,55,55,35,35 (0..100 = -12..+12 dB) |
| `peq_mode`, `peq*_gain` | 0, all 0 | parametric EQ off |
| `speaker_drc_enable` | 0 | DRC off (threshold 12, decay 5) |
| `avc_mode` | 0 | auto volume off |
| `surround_mode` | 0 | off |
| `spk_delay`, `owa_delay` (+ offsets) | 0 | lip-sync delay, ms, 0..500 per source, via ALSA `DelayLine1..4 Time Set` |
| `speaker_gain` ([OutGain]) | 26 | the codec line-out level (-7.5 dB) |
| `volume_curve` | quarter-dB per index | /oem copy: 1 = -52.5 dB, 20 = -42.8, 50 = -22, 60 = -17, 100 = 0 dB |
The `/vendor` copy has a flatter low end (index 10-49 = -32 .. -22.5 dB); the `/oem` copy wins.

## Lip-sync
- **Stock:** `spk_delay` -> `trid_delayline*_put` in snd_alsa_trid.ko: samples = ms x 48768 / 1000, then
  `Trid_Audio_Output_DelayLine_Set` (AUDBRG delay-line DRAM buffers + AUDIF dly stream + DSP DELAY1) [C,
  re/drivers-tv/dis/snd_alsa_trid.dis]. Default 0, so stock's picture/sound alignment comes from its low-latency
  hardware video path, not from a delay [I].
- **Mainline:** the MSP driver bypasses DELAY1 (stock spends 2 ms there); the DRAM loop is not implemented
  ("skipping it was judged lossless") [S, upstream docs/subsystems/audio.md]. Upstream judged HDMI lip-sync by ear
  "perfect, synchronous" on Linux with a hardware display path [S].
- **Our Android, HDMI-in:** the picture goes HDMI-RX -> V4L2 capture -> HDMI app (GLES) -> SurfaceFlinger, likely
  several frames more than stock, while the sound still takes the DSP's direct path -> audio probably early [I].
  Measure (test E). If > ~40 ms: first fewer buffers in the HDMI app; a DSP delay needs a kernel feature (AUDBRG
  delay-line DRAM loop + DELAY1 source + an ALSA control, register formats in snd_alsa_trid.ko) - a project of its
  own, not started.
- **Our Android, video apps:** A/V sync = the HAL's presentation position. RPi HAL (`StreamAlsaMonoPipe`): frames
  go AudioFlinger -> HAL pipe (~85 ms) -> I/O thread (up to a buffer) -> ALSA ring (4 x 1024 frames); the position
  is "accepted - ring fill - one buffer" (`alsa_utils` copy, a fixed guess) [C, code]. Startup also drops 4096 frames
  when the pipe is full [C, log 2026-12-06 13:12]. Patch 0050: the I/O thread writes only what the ring takes
  without blocking, counts frames into ALSA, and the position = frames into ALSA - ring fill, mapped back to the
  framework's count (drops included); latency = pipe + ring; `ro.vendor.audio.output_delay_ms` for any fixed delay
  after ALSA.

## Codec and DSP controls (mainline, our kernel) [C, driver code]
| Card | Control | Use |
|---|---|---|
| codec (`H713 Audio Codec`, card 0) | `DAC Playback Volume` 0..63 | digital, 63 = 0 dB |
| | `Line Out Playback Volume` 0..31 | = stock's `Speaker Volume`, 1.5 dB steps, 31 = 0 dB, 26 = -7.5 dB |
| | `Line Out Playback Switch` | off at boot - nothing plays until set |
| | `DAC Source` APB / I2S | Android FIFO or the DSP; with I2S an APB stream at another rate is refused (EBUSY) |
| | `I2S Rate` 32000/44100/48000 | the DSP side's clock; 48000 with the mixed graph |
| DSP (`hy310hdmi`, DSP card) | `HDMI Audio Switch` | HDMI receiver input on |
| | `HDMI Playback Volume` 0..400 | VOLUME1/2 after the mixer, quarter dB, 400 = 0 dB (both inputs) |
| | `HDMI Mute Switch` / `HDMI Input Mute Switch` | master mute / HDMI branch only |
| | PCM 0 "bridge" | Android into the DSP, 48 kHz S16 stereo only, ring up to 64 KiB |
Not exposed by mainline: GEQ, PEQ, DRC, AVC, surround, DELAY1 coefficients. The modules sit in the graph at their
power-on values (transparent as far as measured).

## Volume: stock vs ours
| Index (of 100) | Stock DSP curve | Android default speaker curve |
|---|---|---|
| 1 | -52.5 dB | -58 dB |
| 20 | -42.8 dB | -40 dB |
| 60 | -17 dB | -17 dB |
| 100 | 0 dB | 0 dB |
Plus the line out: stock -7.5 dB, ours -40.5 dB. So a new curve is not needed; the line level is the ceiling and
the user picks it by day (test C). Raising it makes every volume step louder by the same dB - set the media
volume low first.

## What we do (build 2)
1. **Mixer script** `hy450_audio_mixer.sh` + `init.hy450.audio.rc` (replace the two tinymix lines in init.hy450.rc):
   level from `persist.vendor.audio.hy450.speaker_level` (default 4), route from
   `persist.vendor.audio.hy450.route` (codec today; bridge after test B), cards found by name, falls back to codec.
2. **0050** correct position/latency (A/V sync), **0051** card by ALSA id (`card:hy310hdmi,dac`), **0052** stock's
   sound modes as a HAL-side 7-band EQ (`persist.vendor.audio.hy450.sound_mode` standard|music|movie|news|user,
   `user_eq`, `highpass_hz`), exact bypass in Standard. Band centres are ours (100, 250, 500, 1k, 2.5k, 5k, 10k Hz,
   Q 1.41): stock's are in the preset tables and were not recovered. Headroom = the measured peak of each mode
   (no clipping, modes are quieter):

   | mode | preamp | 50 Hz | 100 | 250 | 500 | 1k | 2.5k | 5k | 10k | 16k |
   |---|---|---|---|---|---|---|---|---|---|---|
   | music | -7.1 | -5.9 | -1.0 | -5.8 | -3.3 | 0.0 | -0.4 | -5.9 | -6.9 | -7.1 |
   | movie | -10.7 | -8.8 | -1.2 | 0.0 | -1.9 | -10.2 | -11.7 | -3.9 | -1.5 | -9.4 |
   | news | -0.6 | -1.4 | -4.6 | -5.2 | -4.7 | -0.2 | -0.1 | -4.5 | -4.6 | -1.1 |
3. Not done (and why): DSP EQ/DRC/delay registers from mainline (not exposed, formats unknown, a wrong AUDIF/island
   access hangs the CPU per upstream); AOSP effects as default post-processing (they take parameters only from an
   app, and stock applies none by default); a settings UI for the sound mode (setprop for now; a Guard-style tile
   is a follow-up).

## Dead ends / cautions
- The NTP8918 amplifier driver with its EQ/DRC tables is not used on the HY450 (no DT node) - see
  vendor-driver-source.md; the speaker hangs off the codec's line out + PA on PL2.
- Lamp-style "it should be in software": the analog speaker level is software (the line-out field); loudness beyond
  stock's 26 is untested for distortion and speaker safety.
- Tests at night: low volume only (user, 2026-12-07).
