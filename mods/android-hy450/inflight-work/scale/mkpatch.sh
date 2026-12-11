#!/bin/bash
# Build 0048 (ffmpeg) and 0049 (ffmpeg_codec2) from scale/{ff,c2}_{a,b}.
set -u
W=<project>/mods/android-hy450/inflight-work/scale
P=<project>/mods/android-hy450/patches
TMP=$HOME/inflight/mkpatch-scale; rm -rf "$TMP"; mkdir -p "$TMP"
mk() {
  rm -rf "$TMP/a" "$TMP/b"; cp -r "$1" "$TMP/a"; cp -r "$2" "$TMP/b"
  ( cd "$TMP" && diff -ruN a b ) > "$TMP/body.diff"
  sed -e 's#^\(--- a/[^\t]*\)\t.*#\1#' -e 's#^\(+++ b/[^\t]*\)\t.*#\1#' -e '/^diff -ruN/d' "$TMP/body.diff" > "$TMP/body2.diff"
  { cat "$3"; echo; echo "---"; cat "$TMP/body2.diff"; } > "$4"
  echo "$4: $(grep -c '^+++ ' "$4") files, $(wc -l < "$4") lines"
}
mk "$W/ff_a" "$W/ff_b" "$W/0048.header" "$P/0048-ffmpeg-v4l2request-scale-down-to-the-display.patch"
mk "$W/c2_a" "$W/c2_b" "$W/0049.header" "$P/0049-ffmpeg_codec2-limit-decoder-output-to-1080p.patch"
git -C ~/aosp17/external/ffmpeg apply --check "$P/0048-ffmpeg-v4l2request-scale-down-to-the-display.patch" && echo 0048 applies
git -C ~/aosp17/external/ffmpeg_codec2 apply --check "$P/0049-ffmpeg_codec2-limit-decoder-output-to-1080p.patch" && echo 0049 applies
