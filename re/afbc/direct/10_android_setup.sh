#!/bin/bash
# Snapshot the files the AFBC Android patches touch (a/ = ~/aosp17 as it is now, b/ = our working copy).
set -e
T=$HOME/aosp17
R=<project>/re/afbc/direct/android
mkdir -p $R
for f in external/ffmpeg/libavutil/hwcontext_v4l2request.c external/ffmpeg/libavutil/hwcontext_v4l2request.h \
         external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.cpp external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.h; do
  mkdir -p $R/a/$(dirname $f) $R/b/$(dirname $f)
  cp $T/$f $R/a/$f
  [ -e $R/b/$f ] || cp $T/$f $R/b/$f
done
find $R -type f | sort
