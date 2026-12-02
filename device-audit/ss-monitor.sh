#!/system/bin/sh
# Start the screensaver (lamp + fan off) and log temps/clocks every 10 s for $1 s (default 180).
D=${1:-180}; P=/sys/devices/system/cpu/cpufreq/policy0
row() { echo "$1 cpu=$(($(cat /sys/class/thermal/thermal_zone0/temp)/100))e-1C gpu=$(($(cat /sys/class/thermal/thermal_zone1/temp)/100))e-1C freq=$(($(cat $P/scaling_cur_freq)/1000))MHz cap=$(($(cat $P/scaling_max_freq)/1000))MHz ss=$(getprop htc.screensave.running) load=$(cut -d' ' -f1 /proc/loadavg) gpu=$(cat /sys/class/misc/mali0/device/power/runtime_status)"; }
row "t=-0s (before)"
service call dreams 1 >/dev/null
s=0; while [ $s -lt $D ]; do sleep 10; s=$((s+10)); row "t=${s}s"; done
