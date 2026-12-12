#!/bin/bash
# Build the ffmpeg codec service + APEX with the AFBC changes (android/b), copy the changed files out to
# android/out, then put ~/aosp17's files back exactly as they were (android/a). Waits for other builds.
set -u
T=$HOME/aosp17
R=<project>/re/afbc/direct/android
OUT=$R/out
mkdir -p $OUT $HOME/afbc-direct
LOG=$HOME/afbc-direct/build-codec-$(date +%Y%m%d-%H%M%S).log
FILES="external/ffmpeg/libavutil/hwcontext_v4l2request.c external/ffmpeg/libavutil/hwcontext_v4l2request.h external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.cpp external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.h"
while pgrep -f '[s]oong_ui --build-mode|[b]in/ninja' > /dev/null; do sleep 10; done
for f in $FILES; do
  cmp -s $T/$f $R/a/$f || { echo "CHANGED in the tree since the snapshot: $f (re-run 10_android_setup.sh and rebase)"; exit 1; }
done
restore() { for f in $FILES; do cp -p $R/a/$f $T/$f; done; echo "tree files restored"; }
trap restore EXIT
for f in $FILES; do cp $R/b/$f $T/$f; done
echo "build log: $LOG"
(
  cd "$T" || exit 1
  source build/envsetup.sh > /dev/null
  lunch aosp_hy450_tv_mali-cp2a-userdebug > /dev/null || exit 1
  m android.hardware.media.c2-service-ffmpeg com.android.hardware.media.c2.ffmpeg
) > "$LOG" 2>&1
rc=$?
tail -n 5 "$LOG"
echo "build rc=$rc"
if [ $rc -ne 0 ]; then grep -n "error:" "$LOG" | head -n 20; exit $rc; fi
IMG=$(find "$T/out/soong/.intermediates/external/ffmpeg_codec2" -type d -path '*com.android.hardware.media.c2.ffmpeg*' -name image.apex | head -n 1)
for f in bin/hw/android.hardware.media.c2-service-ffmpeg lib64/libavcodec.so lib64/libavutil.so lib64/libffmpeg_utils.so; do
  cp "$IMG/$f" "$OUT/" || exit 1
done
( cd "$OUT" && sha256sum android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so > SHA256SUMS && cat SHA256SUMS )
strings "$OUT/libavutil.so" | grep -c 'AFBC buffers refused'
strings "$OUT/android.hardware.media.c2-service-ffmpeg" | grep -c 'AFBC block'
