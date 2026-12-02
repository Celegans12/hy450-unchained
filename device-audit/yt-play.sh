#!/system/bin/sh
# Play a public YouTube test video (Big Buck Bunny, Blender Foundation) for 40 s, then home.
input keyevent KEYCODE_WAKEUP; sleep 2
am start -a android.intent.action.VIEW -d "https://www.youtube.com/watch?v=aqz-KE-bpKQ" -p com.google.android.youtube.tv 2>&1 | tail -1
sleep 40
dumpsys media.player 2>/dev/null | grep -iE "mime|codec" | head -5
dumpsys media.codec 2>/dev/null | head -0
logcat -d | grep -iE "OMX.allwinner|vp9|av01|av1|hevc|c2\.|MediaCodec.*(create|configure)" | tail -8
input keyevent KEYCODE_HOME; sleep 2
echo "== hy450fix log (non-H.264 path = cedar_go)"
grep -E "^cedar_go|^cedar mmap|^hidtvreg|^demux|^memremap" /proc/hy450fix
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
