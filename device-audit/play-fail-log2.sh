#!/system/bin/sh
logcat -d -v brief | grep -E "^[EW]/" | grep -viE "BufferQueue|Choreographer|AudioManager|ActivityTaskManager" | sed -n '/VeInitialize/,$p' | head -60
echo "== TvdVideo / player messages"
logcat -d | grep -iE "TvdVideo|onError|unsupport|not support|MEDIA_ERROR|what=|extra=" | tail -20
