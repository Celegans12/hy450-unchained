#!/system/bin/sh
# Read-only: GPU runtime-PM status and active/suspended time over 30 s at the home screen.
D=/sys/class/misc/mali0/device/power
input keyevent KEYCODE_WAKEUP; input keyevent KEYCODE_HOME; sleep 3
a1=$(cat $D/runtime_active_time); s1=$(cat $D/runtime_suspended_time)
for i in 1 2 3 4 5 6; do echo "$(cat $D/runtime_status)"; sleep 5; done | sort | uniq -c
a2=$(cat $D/runtime_active_time); s2=$(cat $D/runtime_suspended_time)
echo "idle home screen 30 s: active=$((a2-a1)) ms suspended=$((s2-s1)) ms"
cat /sys/class/misc/mali0/device/power/autosuspend_delay_ms
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp) gpu_zone=$(cat /sys/class/thermal/thermal_zone1/temp)"
