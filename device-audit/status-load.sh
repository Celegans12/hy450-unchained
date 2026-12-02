#!/system/bin/sh
# Read-only: load, CPU clocks (readable files only), GPU runtime state, top CPU users.
echo "load: $(cat /proc/loadavg)"
for p in /sys/devices/system/cpu/cpufreq/policy*; do echo "$(basename $p) cur=$(cat $p/scaling_cur_freq 2>/dev/null) gov=$(cat $p/scaling_governor 2>/dev/null)"; done
echo "gpu runtime: $(cat /sys/class/misc/mali0/device/power/runtime_status 2>/dev/null)"
top -b -n 1 -m 8 2>/dev/null | tail -10
