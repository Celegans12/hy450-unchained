#!/system/bin/sh
# Smoothness A/B round (2026-12-12, re/smooth/REPORT.md items 2, 4, 6): bench.sh per variant + cpufreq transitions,
# temperature, major faults. Restores every setting at the end. Output /data/local/tmp/smooth_ab.txt
O=/data/local/tmp/smooth_ab.txt; P=/sys/devices/system/cpu/cpufreq/policy0
svc power stayon true
st() { echo "  trans=$(cat $P/stats/total_trans) temp=$(cat /sys/class/thermal/thermal_zone0/temp) pgmaj=$(grep pgmajfault /proc/vmstat | cut -d' ' -f2) memavail=$(grep MemAvailable /proc/meminfo | tr -s ' ' | cut -d' ' -f2)"; }
run() { echo "== $1 $(date +%T)" >> $O; st >> $O; while [ $(cat /sys/class/thermal/thermal_zone0/temp) -gt 80000 ]; do sleep 5; done; sh /data/local/tmp/bench.sh $1 > /dev/null 2>&1; cat /data/local/tmp/bench/$1.txt >> $O; st >> $O; }
: > $O
run base1
echo 1512000 > $P/scaling_min_freq; run minf1512; echo 480000 > $P/scaling_min_freq
setprop debug.hwui.app_memory_policy default; am force-stop com.google.android.tvlauncher; am force-stop com.google.android.youtube.tv; am force-stop com.android.vending; am force-stop com.android.tv.settings; sleep 3
run hwuidefault; setprop debug.hwui.app_memory_policy ""; am force-stop com.google.android.tvlauncher
echo 100 > /proc/sys/vm/swappiness; echo 0 > /proc/sys/vm/page-cluster; run swap100; echo 60 > /proc/sys/vm/swappiness; echo 3 > /proc/sys/vm/page-cluster
run base2
echo "== end $(date +%T)" >> $O
svc power stayon false
