#!/system/bin/sh
# Read-only: saved limits; what holds /dev/mali0 and which init services they are (for the driver swap).
cat /data/adb/hy450/hy450fix.limits; ls /data/adb/hy450
echo "== mali module"; grep mali_kbase /proc/modules
echo "== holders of /dev/mali0"
for p in /proc/[0-9]*; do ls -l $p/fd 2>/dev/null | grep -q '/dev/mali0' && echo "$(cat $p/comm) pid=${p#/proc/} ppid=$(awk '/^PPid/{print $2}' $p/status) cmd=$(tr '\0' ' ' < $p/cmdline | cut -c1-80)"; done
echo "== graphics-related init services"
getprop | grep -E "init\.svc\." | grep -iE "composer|gralloc|surfaceflinger|bootanim|zygote|tvserver|hwc|display|media|camera|audio"
