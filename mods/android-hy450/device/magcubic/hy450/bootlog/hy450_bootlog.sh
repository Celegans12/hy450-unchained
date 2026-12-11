#!/system/bin/sh
# hy450_bootlog.sh: started by hy450-bootlog.rc at post-fs. Per boot a directory hy450-log/boot-N on hy450_boot.
# Runs for the whole session: new kernel lines are appended and everything (logcat too) is synced every 5 s, so
# pulling the power or a hard hang loses at most ~5 s (2026-12-07: hangs happen long after boot; the first
# version stopped its synced loop after 15 min).
# Size cap (build 2e, 2026-12-11: the logs of 4 boots filled the 64 MiB hy450_boot on the stick next to the
# 27 MB kernel): at most KEEP boot directories (the current one included), logcat 3 x 2 MiB, dmesg rotated at
# 4 MiB (one old part kept), and a budget for the whole hy450-log tree (default 20 MiB) plus a free-space floor
# (4 MiB): when either is crossed, the oldest boot directory goes first, then the current boot's old parts.
# On an eMMC boot (hy450.root=emmc) it also stops the pre-init logger hy450log, which rewrites the whole kernel
# ring buffer every 3 s (fine on a stick, needless wear on the eMMC once Android logs here itself).
M=/mnt/vendor/hy450log
KEEP=3
BUDGET_KB=${HY450_BOOTLOG_BUDGET_KB:-20480}
FLOOR_KB=4096
DMESG_MAX=4194304
grep -q " $M " /proc/mounts || { echo "hy450_bootlog: $M not mounted" > /dev/kmsg; exit 1; }
if grep -q "hy450.root=emmc" /proc/cmdline; then
	pkill -x hy450log && echo "hy450_bootlog: eMMC boot, pre-init logger stopped (Android logs from here)" > /dev/kmsg
fi
L=$M/hy450-log; mkdir -p $L
n=$(cat $L/boot-count 2>/dev/null); n=$((${n:-0} + 1)); echo $n > $L/boot-count
B=$L/boot-$n; mkdir -p $B
for o in $(ls -d $L/boot-[0-9]* 2>/dev/null); do [ ${o##*-} -le $((n - KEEP)) ] && rm -rf $o; done
echo "hy450_bootlog: boot $n logging to hy450_boot:/hy450-log/boot-$n" > /dev/kmsg

# cap: delete the oldest boot directory while over the budget or under the free-space floor; with only the
# current boot left, drop its rotated parts (old dmesg part, old logcat parts)
cap() {
	while true; do
		used=$(du -sk $L 2>/dev/null | cut -f1)
		free=$(df -k $M 2>/dev/null | tail -1 | awk '{print $4}')
		[ ${used:-0} -le $BUDGET_KB ] && [ ${free:-0} -ge $FLOOR_KB ] && return 0
		oldest=""
		for o in $(ls -d $L/boot-[0-9]* 2>/dev/null); do
			i=${o##*-}; [ "$i" = "$n" ] && continue
			{ [ -z "$oldest" ] || [ $i -lt ${oldest##*-} ]; } && oldest=$o
		done
		if [ -n "$oldest" ]; then
			rm -rf $oldest; echo "hy450_bootlog: size cap, removed ${oldest##*/}" > /dev/kmsg
		elif [ -f $B/dmesg.1.txt ] || [ -f $B/logcat.txt.2 ] || [ -f $B/logcat.txt.1 ]; then
			rm -f $B/dmesg.1.txt $B/logcat.txt.2 $B/logcat.txt.1
		else
			return 1   # nothing left to delete but the live files: keep going, the per-file caps bound them
		fi
	done
}
cap

cat /proc/cmdline > $B/cmdline.txt; uname -a >> $B/cmdline.txt
logcat -b all -v threadtime -f $B/logcat.txt -r 2048 -n 2 &
t=0; dumped=0; lines=0
while true; do
	# kernel log: append only what is new (the ring buffer may wrap: then start over from its beginning)
	total=$(dmesg | wc -l)
	[ $total -lt $lines ] && lines=0
	dmesg | tail -n +$((lines + 1)) >> $B/dmesg.txt; lines=$total
	# rotate at DMESG_MAX: one old part kept
	[ $(stat -c %s $B/dmesg.txt 2>/dev/null || echo 0) -gt $DMESG_MAX ] && mv -f $B/dmesg.txt $B/dmesg.1.txt
	if [ "$(getprop sys.boot_completed)" != 1 ] || [ $t -lt 60 ]; then
		getprop > $B/props.txt
		ps -A -o PID,PPID,STAT,WCHAN,TIME,NAME > $B/ps.txt
	fi
	# every minute: temperatures, clocks and load (for hangs: the last state before), and the size cap
	if [ $((t % 60)) = 0 ]; then
		echo "$(date +%T) up=$(cut -d' ' -f1 /proc/uptime) cpu=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/thermal/thermal_zone1/temp) f=$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq) load=$(cut -d' ' -f1-3 /proc/loadavg)" >> $B/state.txt
		cap
	fi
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
