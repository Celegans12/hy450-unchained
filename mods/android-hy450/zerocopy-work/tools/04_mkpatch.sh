#!/bin/bash
# Build patches 0044 (ffmpeg_codec2) and 0045 (ffmpeg) from the a/ b/ working copies and apply-check them
# against the current trees in ~/aosp17 (git apply --check writes nothing).
set -u
W=<project>/mods/android-hy450/zerocopy-work
P=<project>/mods/android-hy450/patches
TMP=$HOME/v2work/mkpatch
rm -rf "$TMP"; mkdir -p "$TMP"

mk() {  # <a dir> <b dir> <header file> <out patch>
  rm -rf "$TMP/a" "$TMP/b"
  cp -r "$1" "$TMP/a"; cp -r "$2" "$TMP/b"
  ( cd "$TMP" && diff -ruN a b ) > "$TMP/body.diff"
  # plain "--- a/x" / "+++ b/x" headers like the other patches
  sed -e 's#^\(--- a/[^\t]*\)\t.*#\1#' -e 's#^\(+++ b/[^\t]*\)\t.*#\1#' -e '/^diff -ruN/d' "$TMP/body.diff" > "$TMP/body2.diff"
  { cat "$3"; echo; echo "---"; cat "$TMP/body2.diff"; } > "$4"
  echo "$4: $(grep -c '^+++ ' "$4") files, $(wc -l < "$4") lines"
}

mk "$W/c2_a" "$W/c2_b" "$W/tools/0044.header" "$P/0044-ffmpeg_codec2-zero-copy-decode-into-output-blocks.patch"
mk "$W/ff_a" "$W/ff_b" "$W/tools/0045.header" "$P/0045-ffmpeg-v4l2request-external-dmabuf-capture-buffers.patch"

echo "== apply-check"
git -C "$HOME/aosp17/external/ffmpeg_codec2" apply --check -v "$P/0044-ffmpeg_codec2-zero-copy-decode-into-output-blocks.patch" 2>&1 | tail -n 3
git -C "$HOME/aosp17/external/ffmpeg" apply --check -v "$P/0045-ffmpeg-v4l2request-external-dmabuf-capture-buffers.patch" 2>&1 | tail -n 3
