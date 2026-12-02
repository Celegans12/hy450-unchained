#!/system/bin/sh
# Read-only: verify module v1.3 + Guard 2.0 after reboot.
s() { echo; echo "===== $*"; }
s "module"; cat /data/adb/modules/hy450_hardening/module.prop | grep version=; ls /data/adb/modules/hy450_hardening/ ; ls /data/adb/hy450
s "module log"; logcat -d -s HY450Hardening:* 2>/dev/null | tail -20
s "root triggers"; for p in persist.appupdate.enable hotack.adb.root persist.vendor.dbgserver init.svc.qw init.svc.dbgserver init.svc.systemmix; do echo "$p=[$(getprop $p)]"; done
s "overlays"; cat /system/bin/hotel_server.sh | tail -1; cat /system/bin/replace_file.sh | tail -1
for f in grant_permission_apps allow_skip_permissions_review porvider_whitelist unknow_source_whitelist; do echo "$f: $(tr '\n' ' ' < /system/etc/$f.ini)"; done
grep -c "^0.0.0.0" /system/etc/hosts; grep -c "^# hy450:" /vendor/usr/keylayout/sunxi-ir.kl
s "/oem"; grep " /oem " /proc/mounts; touch /oem/.hy450_rw_test 2>&1; rm -f /oem/.hy450_rw_test 2>/dev/null
s "nodes"; ls -l /dev/hidtvreg /dev/sunxi_memremap /dev/cpu_comm /dev/demux /dev/mcu_comm /dev/cedar_dev /dev/cedar_go /dev/sunxi_smc /dev/block/mmcblk0
s "firewall"; iptables -S INPUT | head -4; iptables -S HY450_IN; iptables -S OUTPUT | head -3; iptables -S HY450_OUT | head -4; ip6tables -S HY450_IN | head -3
s "thermal"; cat /sys/class/thermal/thermal_zone0/trip_point_1_temp; cat /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq; cat /sys/class/thermal/thermal_zone0/temp
s "apps"; pm list packages -d | grep -E "hyk_test|softwinner.update|storeos|htcotaupdate|expandsdk|eventupload"
dumpsys package com.android.toofifi | grep -A2 "disabledComponents" | head -4
s "guard / power key"; dumpsys package org.hy450.guard | grep -m1 versionName; getprop persist.sys.power_package; getprop persist.sys.power_class
s "accel IRQ/s"; a=$(grep -m1 stk /proc/interrupts | awk '{s=0; for(i=2;i<=5;i++) s+=$i; print s}'); sleep 5; b=$(grep -m1 stk /proc/interrupts | awk '{s=0; for(i=2;i<=5;i++) s+=$i; print s}'); echo "$(( (b-a)/5 ))/s"
s "processes still holding memory devices"
for p in /proc/[0-9]*; do l=$(ls -l $p/fd 2>/dev/null | grep -oE '/dev/(hidtvreg|sunxi_memremap|cpu_comm|demux|mcu_comm|cedar_dev|cedar_go|sunxi_smc)' | sort -u | tr '\n' ' '); [ -n "$l" ] && echo "$(cat $p/comm) -> $l"; done
s "errors since boot (denied/failed opens of those nodes)"; logcat -d 2>/dev/null | grep -iE "hidtvreg|cpu_comm|mcu_comm|cedar|demux|memremap" | grep -iE "fail|denied|error|permission" | tail -10
s "health"; getenforce; uptime
