#!/system/bin/sh
# Read-only: did the r38p2 driver load at boot, and is everything else still in place?
echo "uptime: $(uptime)"
cat /sys/module/mali_kbase/version; grep mali_kbase /proc/modules
logcat -d -s HY450Hardening:* | grep -vE "^-----"
ls /data/adb/hy450; cat /data/adb/hy450/mali_r38.tries 2>/dev/null || echo "tries counter cleared (boot completed OK)"
dmesg | grep -iE "sunxi gpu|Kernel DDK|mali.*(fault|error|reset)" | tail -5
dumpsys SurfaceFlinger | grep -m1 GLES
head -1 /proc/hy450fix; grep " /oem " /proc/mounts | cut -d' ' -f4 | cut -d, -f1
grep -iE "pll-gpu|^ *gpu " /sys/kernel/debug/clk/clk_summary
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
