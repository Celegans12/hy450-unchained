# MPEG-4 Part 2 / H.263 in the video engine: live test (2026-12-12)

Nothing here writes a partition. Everything is undone by `m4-live.sh off` or a reboot.

## What is being tested
- Kernel 0924 (`~/build/h713/mainline/patches/kernel/0924-...`, copy in `mods/mainline-hy450/patches-av1/`):
  cedrus MPEG-4 backend + HY450-private uAPI, module `sunxi-cedrus.ko` built from cedrus-0923 + 0924 against
  the running tree (ecfeb92b, vermagic `6.18.38 SMP preempt mod_unload modversions aarch64`).
- Android 0055 (ffmpeg hwaccel) + 0056 (ffmpeg_codec2 selection). Built files below.
- Defaults: progressive MPEG-4 SP/ASP (I/P/B, packed DivX, resync markers, MPEG quant) and baseline H.263 go
  to the engine. Quarter-sample, GMC and interlaced are opt-in (properties below) until a hash check says
  they are exact.

## Files (PC -> /data/local/tmp/mpeg4hw)
| PC (WSL `~/build/h713/mpeg4-work/out/`, copy in `mods/android-hy450/mpeg4-hw/out/`) | device |
|---|---|
| sunxi-cedrus-mpeg4.ko | /data/local/tmp/mpeg4hw/sunxi-cedrus-mpeg4.ko (loaded with insmod) |
| android.hardware.media.c2-service-ffmpeg | bind over /apex/com.android.hardware.media.c2.ffmpeg/bin/hw/android.hardware.media.c2-service-ffmpeg |
| libavcodec.so | bind over /apex/com.android.hardware.media.c2.ffmpeg/lib64/libavcodec.so |
| libavutil.so | bind over /apex/com.android.hardware.media.c2.ffmpeg/lib64/libavutil.so |
| libffmpeg_utils.so | bind over /apex/com.android.hardware.media.c2.ffmpeg/lib64/libffmpeg_utils.so |
| device/m4-live.sh, device/m4-test.sh | /data/local/tmp/mpeg4hw/ |
| clips/* | /data/local/tmp/clips/ (next to the existing mpeg4_1080p30.mp4) |

`out/SHA256SUMS` has the hashes. The media codec XML needs no change (c2.ffmpeg.mpeg4/h263 already allow
2048x2048).

## Steps
```
adb push out/sunxi-cedrus-mpeg4.ko out/android.hardware.media.c2-service-ffmpeg out/libavcodec.so \
         out/libavutil.so out/libffmpeg_utils.so device/m4-live.sh device/m4-test.sh /data/local/tmp/mpeg4hw/
adb push clips/. /data/local/tmp/clips/
adb shell su -c 'sh /data/local/tmp/mpeg4hw/m4-live.sh on'
```
`on` = `setprop ctl.stop vendor.media.c2.ffmpeg`, bind mounts (labels copied from the APEX files), `rmmod
hantro_vpu; rmmod sunxi_cedrus; insmod sunxi-cedrus-mpeg4.ko; insmod /data/local/tmp/vf-hantro.ko`,
`setprop ctl.start vendor.media.c2.ffmpeg`. Check:
```
adb shell su -c 'sh /data/local/tmp/mpeg4hw/m4-live.sh status; dmesg | grep -i -E "cedrus|WARN" | tail'
adb shell su -c 'for d in /dev/video*; do v4l2-ctl -d $d --list-formats-out 2>/dev/null | grep -q HM4V && echo "$d has HM4V"; done'
```
(no v4l2-ctl: the codec service log says `V4L2 MPEG-4 Part 2 decoder (HY450 cedrus) present` on the first
MPEG-4 open: `logcat -s HWACCEL`). A kernel `Unknown pixelformat` WARN must not appear.

1. Smoke: `adb shell su -c '/data/local/tmp/inflight/codecbench /data/local/tmp/clips/mpeg4_1080p30.mp4 fast'`
   then `logcat -d | grep -i -E "openDecoder|hw = |video engine|v4l2"`: expect `hw = yes` and no
   `not taken by the video engine`; cedrus interrupts in /proc/interrupts grow by about (frames x packets).
2. Bit-exactness (engine vs software, same build; software = `persist.vendor.ffmpeg_codec2.v4l2.mpeg4=false`,
   read per decoder open):
   `adb shell su -c 'sh /data/local/tmp/mpeg4hw/m4-test.sh check base'`
   Every clip must print `check: IDENTICAL` and `seek: IDENTICAL` (seek runs with inflight=0 so the frames
   dropped at the flush are the same on both paths). Results in /data/local/tmp/mpeg4hw/res/base/ (FRAME lists,
   logcat.txt, dmesg.txt).
3. Speed: `adb shell su -c 'sh /data/local/tmp/mpeg4hw/m4-test.sh perf base'` (fast fps engine vs software,
   paced CPU). Goal: mpeg4_1080p30 > 113 fps (stock), today 94 in software.
4. Opt-in features, one at a time, each with its own clip:
   `M4_QPEL=1 sh m4-test.sh check qpel xvid_qpel_1080p.mkv`,
   `M4_GMC=1 sh m4-test.sh check gmc xvid_gmc_1080p.mkv`,
   `M4_ILACE=1 sh m4-test.sh check ilace m4_interlaced_1080i.mp4`.
   IDENTICAL = the feature can become default (change the property default in 0056). Without the flag the same
   clip must decode in software (logcat: `software (the video engine does not take it)`).
5. If pictures are wrong everywhere (hashes differ from frame 0, or green/garbage), A/B the output path the
   vendor uses: `echo 1 > /sys/module/sunxi_cedrus/parameters/mpeg4_rot_out` and re-run step 2 on one clip.
6. Robustness: seek 20 times in a player (VLC -> hardware decoding) on m4_bf2_1080p.mp4; then play an H.264 and
   an MPEG-4 clip alternately (codec switch resets the engine); `dmesg` must stay free of "timed out", IOMMU
   faults and "Failed to setup decoding job".

## Undo
`adb shell su -c 'sh /data/local/tmp/mpeg4hw/m4-live.sh off [the cedrus module you had loaded]'` (default
/vendor/lib/modules/sunxi-cedrus.ko; give the 0923 test module path if that was the running one), or reboot.

## Clips (made on the PC from zerocopy-work/clips/h264_1080p.mp4 with FFmpeg 8.1.1, 8 s)
| clip | what it covers |
|---|---|
| m4_bf2_1080p.mp4 | lavc mpeg4, 2 B-frames, H.263 quant |
| m4_mpegquant_resync_1080p.mp4 | MPEG quant matrices, resync markers (-ps 1500), 1 B-frame |
| m4_resync_small_720p.mp4 | many small video packets (-ps 400), I/P |
| xvid_bf2_1080p.mkv | libxvid, B-frames (Xvid workarounds) |
| xvid_qpel_1080p.mkv | Xvid quarter-sample (opt-in) |
| xvid_gmc_1080p.mkv | Xvid GMC, 3 S-VOPs (opt-in) |
| m4_interlaced_1080i.mp4 | field DCT/ME, tff (opt-in) |
| h263_4cif.3gp | baseline H.263 704x576, no GOB headers |
| h263_cif_gob.3gp | baseline H.263 CIF with GOB headers (-ps 200) |
