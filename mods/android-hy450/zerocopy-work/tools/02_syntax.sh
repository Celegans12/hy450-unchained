#!/bin/bash
# Syntax-only compile of the edited files with the exact clang command soong uses for them in ~/aosp17.
# Reads ~/aosp17 (headers, clang, ninja files) but writes nothing there. The edited copies come first on the
# include path and replace the original source file.
set -u
W=<project>/mods/android-hy450/zerocopy-work
T=$HOME/aosp17
CACHE=$HOME/v2work/cmds
mkdir -p "$CACHE"

compile() {
  local src="$1" edited="$2"
  local key
  key=$(echo "$src" | tr '/' '_')
  echo "=== $src"
  if [ ! -s "$CACHE/$key" ]; then
    python3 "$W/tools/ninja_cmd.py" "$T/out/soong" aosp_hy450_tv_mali "$src" > "$CACHE/$key" || { cat "$CACHE/$key"; rm -f "$CACHE/$key"; return 1; }
  fi
  local cc flags
  cc=$(sed -n 1p "$CACHE/$key")
  flags=$(sed -n 2p "$CACHE/$key")
  ( cd "$T" && eval "$cc -fsyntax-only -I$W/ff_b -I$W/c2_b -I$W/c2_b/ffmpeg_utils $flags -Wno-error $edited" ) > "$CACHE/$key.log" 2>&1
  local rc=$?
  grep -E 'error|warning' "$CACHE/$key.log" | grep -v 'Wno-' | head -n 30
  echo "rc=$rc"
}

compile external/ffmpeg/libavutil/hwcontext_v4l2request.c "$W/ff_b/libavutil/hwcontext_v4l2request.c"
compile external/ffmpeg/libavcodec/v4l2_request.c "$W/ff_b/libavcodec/v4l2_request.c"
compile external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.cpp "$W/c2_b/C2FFMPEGVideoDecodeComponent.cpp"
compile external/ffmpeg_codec2/C2FFMPEGVideoDecodeInterface.cpp "$W/c2_b/C2FFMPEGVideoDecodeInterface.cpp"
