#!/bin/bash
# Which files does the ffmpeg codec APEX carry, and where do the module outputs land? (read-only)
cd "$HOME/aosp17/out" || exit 1
ls -d target/product/*/ 2>/dev/null
find soong/.intermediates/external/ffmpeg_codec2 -maxdepth 4 -type d -name '*image*' 2>/dev/null | head -n 5
D=$(find soong/.intermediates/external/ffmpeg_codec2 -type d -path '*com.android.hardware.media.c2.ffmpeg*' -name 'image.apex' 2>/dev/null | head -n 1)
echo "image dir: $D"
[ -n "$D" ] && find "$D" -type f | sed "s#$D/##" | sort
