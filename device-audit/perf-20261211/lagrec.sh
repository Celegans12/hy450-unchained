# Background recorder for real-remote lag (2026-12-11). Output in /data/local/tmp/lag. Ends at the next reboot.
O=/data/local/tmp/lag; mkdir -p $O
IR=$(for e in /sys/class/input/event*; do [ "$(cat $e/device/name)" = sunxi-ir ] && echo /dev/input/${e##*/}; done)
KEY=$(for e in /sys/class/input/event*; do [ "$(cat $e/device/name)" = gpio-keys ] && echo /dev/input/${e##*/}; done)
echo "ir=$IR key=$KEY start $(date +%T)" > $O/info.txt
getevent -lt $IR >> $O/ir.txt 2>&1 &
logcat -v threadtime -f $O/logcat.txt -r 4096 -n 4 &
while true; do
  echo "$(date +%T.%3N) t=$(cat /sys/class/thermal/thermal_zone0/temp) f=$(cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq | tr '\n' ,) load=$(cut -d' ' -f1-3 /proc/loadavg) avail=$(grep MemAvailable /proc/meminfo | tr -s ' ' | cut -d' ' -f2) psi_cpu=$(head -1 /proc/pressure/cpu | cut -d' ' -f2) psi_io=$(head -1 /proc/pressure/io | cut -d' ' -f2) majflt=$(grep pgmajfault /proc/vmstat | cut -d' ' -f2) fg=$(dumpsys activity activities | grep -m1 topResumedActivity | grep -o '[a-z.]*/[^ }]*')" >> $O/stats.txt
  sleep 10
done
