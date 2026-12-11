#!/bin/bash
# V2 zero-copy: build the ffmpeg codec service + APEX with patches 0044/0045, copy the 4 changed files out,
# then take the patches out of ~/aosp17 again (the tree stays as other sessions expect it until 0044/0045
# are registered in 161). Run as user in WSL, only when no other build is running.
set -u
W=<project>/mods/android-hy450/zerocopy-work
P=<project>/mods/android-hy450/patches
P44=$P/0044-ffmpeg_codec2-zero-copy-decode-into-output-blocks.patch
P45=$P/0045-ffmpeg-v4l2request-external-dmabuf-capture-buffers.patch
T=$HOME/aosp17
OUT=$W/out
LOG=$HOME/v2work/build-$(date +%Y%m%d-%H%M).log

if pgrep -f 'soong_ui|bin/ninja' > /dev/null; then echo "another build is running"; exit 1; fi
last=$(ls -t "$HOME"/build/h713/build2c-*.log 2>/dev/null | head -n 1)
if [ -n "$last" ] && ! tail -n 1 "$last" | grep -q '^== end'; then echo "build 2c ($last) has not ended"; exit 1; fi

applied=0
cleanup() {
  if [ $applied -ge 1 ]; then git -C "$T/external/ffmpeg" apply -R "$P45" && echo "0045 taken out again"; fi
  if [ $applied -ge 2 ]; then git -C "$T/external/ffmpeg_codec2" apply -R "$P44" && echo "0044 taken out again"; fi
}
trap cleanup EXIT

git -C "$T/external/ffmpeg" apply --check "$P45" || exit 1
git -C "$T/external/ffmpeg_codec2" apply --check "$P44" || exit 1
git -C "$T/external/ffmpeg" apply "$P45" && applied=1
git -C "$T/external/ffmpeg_codec2" apply "$P44" && applied=2

echo "build log: $LOG"
(
  cd "$T" || exit 1
  source build/envsetup.sh > /dev/null
  lunch aosp_hy450_tv_mali-cp2a-userdebug > /dev/null || exit 1
  m android.hardware.media.c2-service-ffmpeg com.android.hardware.media.c2.ffmpeg
) > "$LOG" 2>&1
rc=$?
tail -n 15 "$LOG"
echo "build rc=$rc"
[ $rc -eq 0 ] || exit $rc

IMG=$(find "$T/out/soong/.intermediates/external/ffmpeg_codec2" -type d -path '*com.android.hardware.media.c2.ffmpeg*' -name image.apex | head -n 1)
mkdir -p "$OUT"
for f in bin/hw/android.hardware.media.c2-service-ffmpeg lib64/libavcodec.so lib64/libavutil.so lib64/libffmpeg_utils.so; do
  cp "$IMG/$f" "$OUT/" || exit 1
done
cp "$W/device/zc-live.sh" "$OUT/"
( cd "$OUT" && sha256sum android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so > SHA256SUMS && cat SHA256SUMS )
# the new code is in: exported symbol check of the hwcontext and the component's log strings
strings "$OUT/android.hardware.media.c2-service-ffmpeg" | grep -c 'zero-copy'
strings "$OUT/libavutil.so" | grep -c 'Decoding into external buffers'
