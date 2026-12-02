#!/system/bin/sh
dmesg | grep -iE "auto-init|init_on" | head -3
echo "boot.log tail:"; tail -3 /data/adb/hy450/boot.log
grep " /oem " /proc/mounts | cut -c1-60
cat /data/adb/hy450/mali_r38.tries 2>/dev/null || echo tries-cleared
cat /sys/module/mali_kbase/version
