#!/bin/bash
# Scale-down: apply 0048 (ffmpeg) + 0049 (ffmpeg_codec2) to ~/aosp17 (on top of 0044/0045), build the
# codec service + APEX, copy the 4 files out. On a failed build the patches are taken out again; on success
# they stay applied (161 reports them as "already applied"). Run as user in WSL, only when no build runs.
set -u
W=<project>/mods/android-hy450/inflight-work
P=<project>/mods/android-hy450/patches
P46=$P/0048-ffmpeg-v4l2request-scale-down-to-the-display.patch
P47=$P/0049-ffmpeg_codec2-limit-decoder-output-to-1080p.patch
T=$HOME/aosp17
OUT=$W/out
mkdir -p "$HOME/inflight"
LOG=$HOME/inflight/build-$(date +%Y%m%d-%H%M).log

if pgrep -f 'soong_ui|bin/ninja' > /dev/null; then echo "another build is running"; exit 1; fi

apply_one() {  # <repo> <patch>
  if git -C "$1" apply --reverse --check "$2" 2>/dev/null; then
    # rebuild after an edit: take the old version out, put the new one in
    echo "$(basename $2) already applied"
  else
    git -C "$1" apply "$2" && echo "$(basename $2) applied" || return 1
  fi
}
if [ "${REAPPLY:-0}" = 1 ]; then
  # REAPPLY=1 OLD46=<file> OLD47=<file>: replace an earlier applied version of the patches
  git -C "$T/external/ffmpeg" apply -R "$OLD46" && echo "old 0046 out"
  git -C "$T/external/ffmpeg_codec2" apply -R "$OLD47" && echo "old 0047 out"
fi
apply_one "$T/external/ffmpeg" "$P46" || exit 1
apply_one "$T/external/ffmpeg_codec2" "$P47" || exit 1

echo "build log: $LOG"
(
  cd "$T" || exit 1
  source build/envsetup.sh > /dev/null
  lunch aosp_hy450_tv_mali-cp2a-userdebug > /dev/null || exit 1
  m android.hardware.media.c2-service-ffmpeg com.android.hardware.media.c2.ffmpeg
) > "$LOG" 2>&1
rc=$?
tail -n 12 "$LOG"
echo "build rc=$rc"
if [ $rc -ne 0 ]; then
  grep -n "error:" "$LOG" | head -n 20
  git -C "$T/external/ffmpeg" apply -R "$P46" && echo "$(basename $P46) taken out again"
  git -C "$T/external/ffmpeg_codec2" apply -R "$P47" && echo "$(basename $P47) taken out again"
  exit $rc
fi

IMG=$(find "$T/out/soong/.intermediates/external/ffmpeg_codec2" -type d -path '*com.android.hardware.media.c2.ffmpeg*' -name image.apex | head -n 1)
for f in bin/hw/android.hardware.media.c2-service-ffmpeg lib64/libavcodec.so lib64/libavutil.so lib64/libffmpeg_utils.so; do
  cp "$IMG/$f" "$OUT/" || exit 1
done
( cd "$OUT" && sha256sum android.hardware.media.c2-service-ffmpeg libavcodec.so libavutil.so libffmpeg_utils.so > SHA256SUMS && cat SHA256SUMS )
strings "$OUT/android.hardware.media.c2-service-ffmpeg" | grep -c 'scales|output limit'
strings "$OUT/libavutil.so" | grep -c 'scales|output limit'
