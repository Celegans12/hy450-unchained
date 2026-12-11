#!/bin/bash
# V2 zero-copy work: copy the current (patched) sources from ~/aosp17 into a/ (original) and b/ (edited)
# trees on the Windows side. Read-only on ~/aosp17.
set -e
D=<project>/mods/android-hy450/zerocopy-work
A=$HOME/aosp17/external
mkdir -p "$D/ff_a/libavutil" "$D/ff_a/libavcodec" "$D/c2_a/ffmpeg_utils"
cp "$A"/ffmpeg/libavutil/hwcontext_v4l2request.h "$A"/ffmpeg/libavutil/hwcontext_v4l2request.c \
   "$A"/ffmpeg/libavutil/hwcontext_v4l2request_internal.h "$D/ff_a/libavutil/"
cp "$A"/ffmpeg/libavcodec/v4l2_request.c "$A"/ffmpeg/libavcodec/v4l2_request.h "$D/ff_a/libavcodec/"
cd "$A/ffmpeg_codec2"
cp C2FFMPEGVideoDecodeComponent.cpp C2FFMPEGVideoDecodeComponent.h C2FFMPEGVideoDecodeInterface.cpp \
   C2FFMPEGCommon.h Android.bp "$D/c2_a/"
cp ffmpeg_utils/ffmpeg_hwaccel.c ffmpeg_utils/ffmpeg_hwaccel.h "$D/c2_a/ffmpeg_utils/"
if [ ! -d "$D/ff_b" ]; then cp -r "$D/ff_a" "$D/ff_b"; fi
if [ ! -d "$D/c2_b" ]; then cp -r "$D/c2_a" "$D/c2_b"; fi
find "$D" -type f -not -path '*/tools/*' | sort
