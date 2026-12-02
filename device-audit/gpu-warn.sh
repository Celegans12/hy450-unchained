#!/system/bin/sh
# Read-only: the WARNINGs printed while the stock mali_kbase was removed, and GPU state now.
dmesg | grep -nE "WARNING:|------------\[ cut here|Unbalanced|unprepared|already disabled|kbase_platform_device_remove|regulator|clk_" | awk -F: '$1>0' | tail -25
echo "== GPU now"
grep mali_kbase /proc/modules; cat /sys/module/mali_kbase/version
ls /sys/class/misc/mali0/device/ | tr '\n' ' '; echo
cat /sys/class/misc/mali0/device/gpuinfo
grep -iE "gpu|mali" /sys/kernel/debug/clk/clk_summary
dmesg | grep -iE "mali" | tail -5
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
