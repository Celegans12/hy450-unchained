echo "== module"; grep version= /data/adb/modules/hy450_hardening/module.prop
logcat -d -s HY450Hardening | tail -2
echo "== accel"; D=$(for i in /sys/class/input/input*; do [ "$(cat $i/name)" = stk83xx ] && echo $i/stk83xx; done)
cat $D/allreg | tr ',' '\n' | grep -E '0x17|0x20'
a=$(grep stk_acc_irq /proc/interrupts | awk '{print $2}'); sleep 10; b=$(grep stk_acc_irq /proc/interrupts | awk '{print $2}'); echo "irq/s=$(( (b-a)/10 ))"
x1=$(cat /sys/devices/platform/prj343x/xyz_data); sleep 2; echo "xyz: $x1 -> $(cat /sys/devices/platform/prj343x/xyz_data)"
echo "== cpu busy 20 s"; set -- $(awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat); b0=$1; i0=$2; sleep 20; set -- $(awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat); echo "busy=$(( 100*($1-b0)/(($1-b0)+($2-i0)) ))% temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
echo "== firewall"; iptables -S INPUT | grep 14035; ip6tables -S INPUT | grep 14035
echo "== perms"; ls -l /sys/class/prj/speedlevel /sys/devices/platform/prj343x/xyz_data
echo "== fan still running"; cat /sys/class/prj/info
echo "== earlier protections"; ls -l /dev/block/mmcblk0; getprop init.svc.qw; unzip -l /system/etc/security/otacerts.zip | awk 'NR==4{print $4}'; grep -c '^0.0.0.0' /system/etc/hosts
echo "== audio service + keystone props"; pidof android.hardware.audio.service; getprop persist.sys.keystone.lt; getprop persist.sys.keystone.update
echo "== errors from vendor apps touching prj/prj343x"; logcat -d | grep -iE 'prj343x|/sys/class/prj|EACCES|Permission denied' | grep -viE 'HY450Hardening|avc:' | tail -8
