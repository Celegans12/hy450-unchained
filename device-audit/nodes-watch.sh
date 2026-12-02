#!/system/bin/sh
# Read-only: every 2 s for $1 seconds (default 360), record which processes hold the
# physical-memory / video devices open, plus temperature. Output: /data/local/tmp/nodes-watch.txt
D=${1:-360}; OUT=/data/local/tmp/nodes-watch.txt
: > $OUT
end=$(( $(cut -d. -f1 /proc/uptime) + D ))
while [ "$(cut -d. -f1 /proc/uptime)" -lt "$end" ]; do
  t=$(cut -d. -f1 /proc/uptime)
  for p in /proc/[0-9]*; do
    l=$(ls -l $p/fd 2>/dev/null | grep -oE '/dev/(hidtvreg|sunxi_memremap|cpu_comm|demux|mcu_comm|cedar_dev|cedar_go|sunxi_smc|video[0-9]*|tvd[0-9]*)' | sort -u | tr '\n' ' ')
    [ -n "$l" ] && echo "$(cat $p/comm 2>/dev/null)|$(awk '/^Uid/{print $2}' $p/status)|$(awk '/^Groups/{$1="";print}' $p/status)|$l" >> $OUT
  done
  echo "T $t temp=$(cat /sys/class/thermal/thermal_zone0/temp) top=$(dumpsys activity activities 2>/dev/null | grep -m1 mResumedActivity | sed 's/.*u0 //;s/ .*//')" >> $OUT
  sleep 2
done
echo DONE >> $OUT
