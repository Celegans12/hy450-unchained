#!/system/bin/sh
# Read-only status snapshot: temperatures, fan/cooling, clocks, screen/screensaver state, load. Changes nothing.
# (Does not touch /sys/class/prj/bl_duty.)
echo "== time/uptime"; date; cat /proc/uptime | awk '{printf "up %.1f h\n", $1/3600}'
echo "== thermal zones (milli-C)"; for z in /sys/class/thermal/thermal_zone*; do echo "$(basename $z) $(cat $z/type 2>/dev/null) temp=$(cat $z/temp 2>/dev/null)"; done
echo "== cooling devices"; for c in /sys/class/thermal/cooling_device*; do echo "$(basename $c) $(cat $c/type) cur=$(cat $c/cur_state)/$(cat $c/max_state)"; done
echo "== prj info (fan/lamp state)"; cat /sys/class/prj/info 2>/dev/null
echo "== screen"; dumpsys power 2>/dev/null | grep -E 'mWakefulness=|mHoldingDisplaySuspendBlocker|Display Power: state' | head -4
echo "screensave=$(getprop htc.screensave.running)"
echo "== cpu"; for p in /sys/devices/system/cpu/cpufreq/policy*; do echo "$(basename $p) cur=$(($(cat $p/scaling_cur_freq)/1000))MHz max=$(($(cat $p/scaling_max_freq)/1000))MHz gov=$(cat $p/scaling_governor)"; done
echo "load: $(cat /proc/loadavg)"
echo "gpu runtime: $(cat /sys/class/misc/mali0/device/power/runtime_status 2>/dev/null)"
echo "== top CPU users"; top -b -n 1 -m 6 2>/dev/null | tail -8
