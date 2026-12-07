# HY450 audio: live test plan for the lead (ADB, low volume)

All over `adb shell` as root on the running build. **Low volume only** (the user does not want loud audio at
night): keep the Android media volume at 3/15 or lower (`cmd media_session volume --stream 3 --set 3`), and never
raise `speaker_level` above today's 4 at night. Every step lists how to undo it. Nothing here writes a partition.
Tests A-C work on today's build (no rebuild); D needs build 2 with patch 0052.

## 0. Read-only state (send me the output)

```sh
cat /proc/asound/cards
for c in 0 1 2; do [ -e /dev/snd/controlC$c ] && { echo "== card $c"; tinymix -D $c; }; done
cat /sys/bus/platform/drivers/sun50i-h713-msp/*/state
cat /sys/kernel/debug/h713-msp/status 2>/dev/null
getprop | grep -E "audio\.(device|pcm|hy450)|flinger_standby"
logcat -d | grep -E "AHAL_StreamPrimary|h713-msp" | tail -20
dumpsys media.audio_flinger | grep -E -i "Hal stream|Frames written|latency|Standby|sample rate" | head -30
```
Answers it gives: the DSP card's number (`hy310hdmi`), the codec's control names (expect `DAC Source`,
`I2S Rate`), the DSP state (`running` expected), the current `DAC Source` (if it reads `I2S` on today's build,
someone switched it by hand for the HDMI test of 2026-12-06 and Android itself would be silent).

## A. A/V sync of Android video (today's build, then build 2 with 0050)

What 0050 fixes: the HAL counts a frame as played when AudioFlinger hands it over, not when it leaves the ALSA
ring. The RPi alsa_utils then subtracts one whole buffer as a guess. Whether that guess is early or late depends on
how full the HAL's pipe is, so measure it:

1. Pipe fill, from numbers (no sound needed beyond a quiet clip): play any video, then twice, 1 s apart:
   ```sh
   cat /proc/asound/card0/pcm0p/sub0/status          # hw_ptr = played, appl_ptr = written to ALSA
   dumpsys media.audio_flinger | grep -E "Frames written|Hal stream"
   ```
   `Frames written - appl_ptr` (both count from the stream's start, standby is off) = frames waiting in the HAL's
   pipe. The current position error is about `pipe - 4096` frames (4096 = the ring; 48 frames = 1 ms).
2. Truth, by eye (quiet beep is enough): play a lip-sync test clip (flash + beep, e.g. YouTube "audio video sync
   test 60fps") at media volume 2-3, film screen and speaker with a phone in slow motion, count frames between
   flash and the start of the beep. Repeat with build 2. Target: |offset| < 40 ms; audio late is the usual error.
3. With build 2, `ro.vendor.audio.output_delay_ms` (default 0) is the knob if a fixed rest offset remains.
   Undo: nothing to undo (read-only).

## B. DSP bridge route: HDMI-in and Android mixed like stock (today's build, no rebuild)

Before: note the DSP card number `N` from step 0 (`hy310hdmi`, probably 1). Media volume at 2-3.
```sh
stop audioserver; stop vendor.audio-rpi                       # closes the codec PCM (else "DAC Source" can be refused)
setprop persist.vendor.audio.pcm.card N                       # the HAL opens the DSP card's bridge PCM
tinymix -D 0 "I2S Rate" 48000
tinymix -D 0 "DAC Source" I2S
tinymix -D N "HDMI Playback Volume" 400
tinymix -D N "HDMI Mute Switch" 0
tinymix -D N "HDMI Input Mute Switch" 0
tinymix -D N "HDMI Audio Switch" 1
start vendor.audio-rpi; start audioserver
```
Check and listen:
- `logcat -d -s AHAL_StreamPrimary | tail` shows "Forcing PCM card N"; during a click/YouTube
  `cat /proc/asound/cardN/pcm0p/sub0/status` says RUNNING and hw_ptr moves.
- UI sounds and YouTube at volume 2-3 audible, same loudness as before (the DSP path is 0 dB; upstream measured
  HDMI vs bridge within 0.07 dB on the HY310). No crackle, no speed change (pitch of a known song).
- Laptop on HDMI with sound: laptop audio audible **and** a UI click on top of it (the mixing); upstream saw HDMI
  drop 3.5 dB while the bridge plays - note it if audible.
- `cat /sys/bus/platform/drivers/sun50i-h713-msp/*/state` stays `running`; `dmesg | grep h713-msp` no timeouts.
- A/V: repeat A.2 once on this route (the DSP adds a few ms).

Undo:
```sh
stop audioserver; stop vendor.audio-rpi
setprop persist.vendor.audio.pcm.card -1
tinymix -D 0 "DAC Source" APB; tinymix -D N "HDMI Audio Switch" 0
start vendor.audio-rpi; start audioserver
```
Pass = audible on both inputs, mixed, no errors over ~10 min of YouTube. Then build 2 uses
`persist.vendor.audio.device=card:hy310hdmi,dac` + `persist.vendor.audio.hy450.route=bridge` (README step 2).

## C. Speaker level (by day only, with the user)

Today 4/31 = -40.5 dB on the line out; stock runs 26 = -7.5 dB with a digital volume in front, so our
loudest is 33 dB below stock's loudest (Android's volume curve is close to stock's, see wiki/audio.md). With media
volume at 3, step the line level up and let the user pick the ceiling:
```sh
tinymix -D 0 "Line Out Playback Volume" 8      # then 12, 16, 20 ... stop at the user's limit, never above 26
```
Build 2: `setprop persist.vendor.audio.hy450.speaker_level <n>` (applied at once by init.hy450.audio.rc and
kept across reboots); the default in device.mk becomes the user's choice. Undo: `... "Line Out Playback Volume" 4`.

## D. Sound modes (build 2 with 0052)

Media volume 2-3, music playing:
```sh
logcat -c
for m in music movie news standard; do setprop persist.vendor.audio.hy450.sound_mode $m; sleep 15; done
logcat -d -s AHAL_Hy450Output
setprop persist.vendor.audio.hy450.user_eq 60,55,50,50,50,55,60; setprop persist.vendor.audio.hy450.sound_mode user
top -H -b -n 1 | grep -i -E "audio|writer" | head      # EQ cost on the HAL's worker thread
setprop persist.vendor.audio.hy450.sound_mode standard
```
Expect: log lines "sound mode movie, preamp -10.7 dB ..." on each change, an audible tone change within a
buffer, "standard (bypass)" at the end; HAL threads within a few % of a core. Modes other than standard are
quieter by their preamp (no clipping by design). Optional: `persist.vendor.audio.hy450.highpass_hz 120` if the
small speaker rattles on bass in movie mode. Undo: `sound_mode standard`.

## E. HDMI-in lip-sync (needs route B)

Laptop plays the sync clip into HDMI, HDMI app shows it, media volume low. Film as in A.2. Expect audio
**early** (the DSP path is a few ms, our picture goes through capture, GLES and SurfaceFlinger). If audio leads by
more than ~40 ms, the options are in wiki/audio.md ("HDMI-in lip-sync"): fewer buffers in the HDMI app first; the
DSP delay line needs kernel work.
