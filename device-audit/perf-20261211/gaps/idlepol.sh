#!/system/bin/sh
# Idle A/B of the Mali power policy (2026-12-11 gap work): ABAB, 5 min each, temp every 15 s; restores always_on.
P=/sys/class/misc/mali0/device/power_policy; O=/data/local/tmp/idlepol.txt; echo "start $(date)" > $O
input keyevent KEYCODE_HOME
for ph in always_on coarse_demand always_on coarse_demand; do
 echo $ph > $P; echo "== $ph $(cat $P)" >> $O
 s0=$(awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat)
 for i in $(seq 1 20); do sleep 15; echo "$(cut -d' ' -f1 /proc/uptime) cpu=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/thermal/thermal_zone1/temp) f=$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq)" >> $O; done
 s1=$(awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat); echo "busy/idle ticks: $s0 -> $s1" >> $O
done; echo always_on > $P; echo "end $(date) policy=$(cat $P)" >> $O
