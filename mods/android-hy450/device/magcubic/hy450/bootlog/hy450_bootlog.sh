#!/system/bin/sh
# hy450_bootlog.sh: started by hy450-bootlog.rc at post-fs. Per boot a directory hy450-log/boot-N on hy450_boot
# (keeps the last 4). Runs for the whole session: new kernel lines are appended and everything (logcat too) is
# synced every 5 s, so pulling the power or a hard hang loses at most ~5 s (2026-12-07: hangs happen long after
# boot; the first version stopped its synced loop after 15 min).
M=/mnt/vendor/hy450log
grep -q " $M " /proc/mounts || { echo "hy450_bootlog: $M not mounted" > /dev/kmsg; exit 1; }
L=$M/hy450-log; mkdir -p $L
n=$(cat $L/boot-count 2>/dev/null); n=$((${n:-0} + 1)); echo $n > $L/boot-count
B=$L/boot-$n; mkdir -p $B
for o in $(ls -d $L/boot-* 2>/dev/null); do [ ${o##*-} -le $((n - 4)) ] && rm -rf $o; done
echo "hy450_bootlog: boot $n logging to hy450_boot:/hy450-log/boot-$n" > /dev/kmsg
cat /proc/cmdline > $B/cmdline.txt; uname -a >> $B/cmdline.txt
logcat -b all -v threadtime -f $B/logcat.txt -r 4096 -n 3 &
t=0; dumped=0; lines=0
while true; do
	# kernel log: append only what is new (the ring buffer may wrap: then start over from its beginning)
	total=$(dmesg | wc -l)
	[ $total -lt $lines ] && lines=0
	dmesg | tail -n +$((lines + 1)) >> $B/dmesg.txt; lines=$total
	if [ "$(getprop sys.boot_completed)" != 1 ] || [ $t -lt 60 ]; then
		getprop > $B/props.txt
		ps -A -o PID,PPID,STAT,WCHAN,TIME,NAME > $B/ps.txt
	fi
	# every minute: temperatures, clocks and load (for hangs: the last state before)
	[ $((t % 60)) = 0 ] && echo "$(date +%T) up=$(cut -d' ' -f1 /proc/uptime) cpu=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/thermal/thermal_zone1/temp) f=$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq) load=$(cut -d' ' -f1-3 /proc/loadavg)" >> $B/state.txt
	# still not booted after 120 s: native stacks of the boot/display chain, once
	if [ $t -ge 120 ] && [ $dumped = 0 ] && [ "$(getprop sys.boot_completed)" != 1 ]; then
		dumped=1
		for p in surfaceflinger servicemanager hwservicemanager vndservicemanager system_server zygote64 bootanimation \
		    android.hardware.composer.hwc3-service.drm android.hardware.graphics.allocator-service \
		    android.hardware.power-service.hy450; do
			for pid in $(pidof $p); do debuggerd -b $pid > $B/stack-$p-$pid.txt 2>&1; done
		done
		dumpsys -l > $B/services.txt 2>&1
		echo "hy450_bootlog: not booted at 120 s, stacks dumped" > /dev/kmsg
	fi
	sync; sleep 5; t=$((t + 5))
done
