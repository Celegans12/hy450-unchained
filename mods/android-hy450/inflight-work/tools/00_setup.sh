#!/bin/bash
# Frames-in-flight work: copy the current sources (with 0044/0045) from ~/aosp17 into a/ (original) and
# b/ (edited) on the Windows side. Read-only on ~/aosp17.
set -e
D=<project>/mods/android-hy450/inflight-work
A=$HOME/aosp17/external
mkdir -p "$D/ff_a/libavutil" "$D/ff_a/libavcodec" "$D/c2_a"
cp "$A"/ffmpeg/libavutil/hwcontext_v4l2request.h "$A"/ffmpeg/libavutil/hwcontext_v4l2request.c \
   "$A"/ffmpeg/libavutil/hwcontext_v4l2request_internal.h "$D/ff_a/libavutil/"
cp "$A"/ffmpeg/libavcodec/v4l2_request.c "$D/ff_a/libavcodec/"
cp "$A"/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.cpp "$A"/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.h "$D/c2_a/"
if [ ! -d "$D/ff_b" ]; then cp -r "$D/ff_a" "$D/ff_b"; fi
if [ ! -d "$D/c2_b" ]; then cp -r "$D/c2_a" "$D/c2_b"; fi
find "$D" -type f -not -path '*/tools/*' | sort
