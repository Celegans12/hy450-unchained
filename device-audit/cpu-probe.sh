C=/sys/devices/system/cpu/cpu0/cpufreq
for f in scaling_governor scaling_cur_freq cpuinfo_cur_freq scaling_min_freq scaling_max_freq cpuinfo_min_freq cpuinfo_max_freq affected_cpus; do printf '%-18s %s [%s]\n' $f "$(cat $C/$f 2>&1)" "$(stat -c '%a %U:%G' $C/$f 2>/dev/null)"; done
ls $C; ls $C/schedutil $C/interactive 2>/dev/null
echo "== stats"; cat $C/stats/time_in_state 2>/dev/null
echo "== who writes cpufreq (init rc)"; grep -rhn -iE 'scaling_(governor|min|max)|cpufreq' /vendor/etc/init /system/etc/init /odm/etc/init 2>/dev/null | head -20
echo "== power HAL / perf"; ls /vendor/bin/hw | grep -iE 'power|perf|thermal'; getprop | grep -iE 'power|perf|boost|vendor.powerhal' | head -15
echo "== load"; cat /proc/loadavg; top -b -n1 -m 12 2>/dev/null | tail -14
