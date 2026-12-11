#!/bin/bash
# Build patches 0046 (ffmpeg) and 0047 (ffmpeg_codec2) from a/ b/ and apply-check them on ~/aosp17
# (which already carries 0044/0045). git apply --check writes nothing.
set -u
W=<project>/mods/android-hy450/inflight-work
P=<project>/mods/android-hy450/patches
TMP=$HOME/inflight/mkpatch
rm -rf "$TMP"; mkdir -p "$TMP"
mk() {  # <a dir> <b dir> <header file> <out patch>
  rm -rf "$TMP/a" "$TMP/b"
  cp -r "$1" "$TMP/a"; cp -r "$2" "$TMP/b"
  ( cd "$TMP" && diff -ruN a b ) > "$TMP/body.diff"
  sed -e 's#^\(--- a/[^\t]*\)\t.*#\1#' -e 's#^\(+++ b/[^\t]*\)\t.*#\1#' -e '/^diff -ruN/d' "$TMP/body.diff" > "$TMP/body2.diff"
  { cat "$3"; echo; echo "---"; cat "$TMP/body2.diff"; } > "$4"
  echo "$4: $(grep -c '^+++ ' "$4") files, $(wc -l < "$4") lines"
}
mk "$W/ff_a" "$W/ff_b" "$W/tools/0046.header" "$P/0046-ffmpeg-v4l2request-frames-in-flight.patch"
mk "$W/c2_a" "$W/c2_b" "$W/tools/0047.header" "$P/0047-ffmpeg_codec2-zero-copy-frames-in-flight.patch"
echo "== apply-check"
git -C "$HOME/aosp17/external/ffmpeg" apply --check -v "$P/0046-ffmpeg-v4l2request-frames-in-flight.patch" 2>&1 | tail -n 2
git -C "$HOME/aosp17/external/ffmpeg_codec2" apply --check -v "$P/0047-ffmpeg_codec2-zero-copy-frames-in-flight.patch" 2>&1 | tail -n 2
