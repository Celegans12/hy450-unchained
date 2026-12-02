#!/system/bin/sh
# Read-only pre-install checks for module v1.3 + Guard 2.0 (2026-12-02). Changes nothing.
s() { echo; echo "===== $*"; }

s "A. Magisk environment"
magisk -v; magisk -V; which resetprop; ls -l /system/vendor /system/product 2>&1 | head -3
mount | grep -E " /(system|vendor|product|oem) " | head
cat /data/adb/magisk/util_functions.sh 2>/dev/null | grep -m1 MAGISK_VER

s "B. Files the module overlays: do they exist, who runs them"
for f in /system/bin/hotel_server.sh /system/bin/replace_file.sh /system/bin/wifi /system/bin/qw \
         /system/etc/porvider_whitelist.ini /system/etc/grant_permission_apps.ini \
         /system/etc/allow_skip_permissions_review.ini /system/etc/unknow_source_whitelist.ini /system/etc/hosts \
         /vendor/usr/keylayout/customer_ir_3412.kl /vendor/usr/keylayout/customer_ir_9088.kl \
         /vendor/usr/keylayout/customer_ir_fc00.kl /vendor/usr/keylayout/sunxi-ir.kl \
         /vendor/usr/keylayout/sunxi-ir-uinput.kl /vendor/usr/keylayout/sunxi-ir-vendor.kl; do
  ls -lZ $f 2>&1
done
grep -rn "hotel_server\|replace_file" /system/etc/init /vendor/etc/init /oem/etc/init 2>/dev/null
grep -rn -B2 -A3 "service dbgserver" /vendor/etc/init 2>/dev/null
for p in persist.sys.hotelserver_run persist.sys.replace_start persist.sys.license_file persist.sys.cp_oem_config \
         persist.sys.install_start persist.vendor.dbgserver persist.appupdate.enable hotack.adb.root; do
  echo "$p=[$(getprop $p)]"; done
getprop | grep -E "init.svc.(dbgserver|qw|hotel|replace|systemmix)"

s "C. Whitelist users: are the kept packages installed; who else is listed nowhere"
for p in com.google.android.katniss com.softwinner.TvdVideo com.htc.hyk_test com.softwinner.update com.android.toofifi; do
  echo "$p: $(pm list packages -f $p 2>/dev/null | grep "=$p$" | head -1) disabled=$(pm list packages -d | grep -c "^package:$p$")"
done
dumpsys package com.android.toofifi | grep -E "UpgradeService|Service\}" | head -5
dumpsys package com.softwinner.update | grep -E "versionName|codePath|flags=" | head -4
dumpsys package com.htc.hyk_test | grep -E "versionName|codePath|BOOT_COMPLETED|enabled=" | head -6
ls /oem/etc 2>/dev/null; ls -la /oem/customer.prop 2>/dev/null; cat /oem/customer.prop 2>/dev/null | head -20

s "D. Input devices and the keylayout each one uses"
dumpsys input | grep -E "^\s+[0-9]+: |Identifier|KeyLayoutFile|Sources" | head -60

s "E. Remote: Bluetooth or IR"
dumpsys bluetooth_manager 2>/dev/null | grep -iE "bonded|name:|remote|rcu" | head -15
settings get secure bluetooth_address >/dev/null 2>&1

s "F. Listening sockets (what the firewall would hit)"
netstat -tulnp 2>/dev/null | grep -vE "^Active|^Proto" | sort -u | head -60

s "G. Firewall tools"
iptables -V; ip6tables -V; iptables -S OUTPUT | head; iptables -L INPUT -n --line-numbers | head

s "H. Thermal trip writable"
ls -l /sys/class/thermal/thermal_zone0/trip_point_1_temp; cat /sys/class/thermal/thermal_zone0/sustainable_power 2>/dev/null
cat /sys/class/thermal/thermal_zone0/k_po /sys/class/thermal/thermal_zone0/k_pu 2>/dev/null

s "I. Physical-memory node creators (ueventd rules)"
grep -hE "hidtvreg|cpu_comm|demux|mcu_comm|memremap|cedar|sunxi_smc|mali" /vendor/ueventd.rc /ueventd.rc /odm/ueventd.rc 2>/dev/null
grep -rhE "hidtvreg|cpu_comm|demux|mcu_comm|memremap|cedar_dev|cedar_go|sunxi_smc" /vendor/etc/init /system/etc/init 2>/dev/null | head

s "J. Power key and dreams"
getprop | grep -iE "power_package|power_class|screenoff|dozing"
dumpsys dreams 2>/dev/null | head -20
dumpsys package org.hy450.guard | grep -E "versionCode|signatures|sharedUser|codePath" | head -5

s "K. Who holds memory devices right now"
for p in /proc/[0-9]*; do
  l=$(ls -l $p/fd 2>/dev/null | grep -oE '/dev/(hidtvreg|sunxi_memremap|cpu_comm|demux|mcu_comm|cedar_dev|cedar_go|sunxi_smc)' | sort -u | tr '\n' ' ')
  [ -n "$l" ] && echo "$(cat $p/comm) pid=${p#/proc/} $(grep -E '^(Uid|Groups)' $p/status | tr '\t\n' '  ') -> $l"
done
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
echo "== end"
