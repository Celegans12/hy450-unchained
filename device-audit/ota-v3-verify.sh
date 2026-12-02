#!/system/bin/sh
# Read-only: state after booting OTA v3 on slot B.
echo "slot=$(getprop ro.boot.slot_suffix) build=$(getprop ro.build.display.id) $(uptime)"
grep -oE "init_on_free=[0-9]|androidboot.selinux=[a-z]+|uboot_message=[^ ]+" /proc/cmdline
dmesg | grep -m1 "mem auto-init"
magisk -v; ls /data/adb/modules; grep version= /data/adb/modules/hy450_hardening/module.prop
logcat -d -s HY450Hardening:* | grep -vE "^-----"
cat /sys/module/mali_kbase/version; head -1 /proc/hy450fix
dumpsys SurfaceFlinger | grep -m1 GLES
grep " /oem" /proc/mounts | cut -d' ' -f2,4 | cut -d, -f1
iptables -S HY450_IN | grep -c DROP
ls /data/adb/hy450; cat /data/adb/hy450/mali_r38.tries 2>/dev/null || echo "mali tries cleared"
echo "== boot control"; getprop | grep -iE "ota|update_engine|boot.slot|bootctrl|sys.boot.reason" | head -8
dumpsys package org.hy450.guard | grep -m1 versionName
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
