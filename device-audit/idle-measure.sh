S=/sys/devices/system/cpu/cpu0/cpufreq/stats/time_in_state
cat $S > /data/local/tmp/tis0; t0=$(cat /proc/stat | head -1)
i0=$(grep -E 'stk|acc' /proc/interrupts | tr -s ' ')
sleep 30
cat $S > /data/local/tmp/tis1; t1=$(cat /proc/stat | head -1)
i1=$(grep -E 'stk|acc' /proc/interrupts | tr -s ' ')
echo "== time in state over 30 s (10 ms units)"; paste /data/local/tmp/tis0 /data/local/tmp/tis1 | awk '{d=$4-$2; if(d>0) printf "%7d kHz: %5.1f%%\n", $1, d/30}'
echo "== cpu busy over 30 s"; echo "$t0
$t1" | awk 'NR==1{for(i=2;i<=NF;i++){a[i]=$i; s0+=$i}; id0=$5+$6} NR==2{for(i=2;i<=NF;i++) s1+=$i; id1=$5+$6; printf "busy %.1f%%\n", 100*(1-(id1-id0)/(s1-s0))}'
echo "== accelerometer interrupts"; echo "before: $i0"; echo "after:  $i1"
echo "== top kernel/user threads"; top -b -n1 -m 8 -H 2>/dev/null | tail -9
echo "== temps"; cat /sys/class/thermal/thermal_zone0/temp /sys/class/thermal/thermal_zone1/temp
rm -f /data/local/tmp/tis0 /data/local/tmp/tis1
