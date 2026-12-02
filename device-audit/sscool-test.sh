#!/system/bin/sh
P=/sys/devices/system/cpu/cpufreq/policy0
echo "before: ss=[$(getprop htc.screensave.running)] max=$(cat $P/scaling_max_freq)"
service call dreams 1 >/dev/null   # IDreamManager.dream()
sleep 8
echo "dreaming: ss=[$(getprop htc.screensave.running)] max=$(cat $P/scaling_max_freq) cur=$(cat $P/scaling_cur_freq)"
input keyevent KEYCODE_WAKEUP; sleep 6
echo "after wake: ss=[$(getprop htc.screensave.running)] max=$(cat $P/scaling_max_freq)"
logcat -d -s HY450Hardening:* | grep -i screensaver | tail -2
