# Dry run of module v1.2 service.sh logic (functions only, no sleep, no loop) + verification.
LOG() { log -t HY450Hardening "$*"; echo "LOG: $*"; }
stk_dir() {
  for i in /sys/class/input/input*; do
    [ "$(cat $i/name 2>/dev/null)" = "stk83xx" ] && [ -d "$i/stk83xx" ] && { echo "$i/stk83xx"; return; }
  done
}
fix_accel() {
  D=$(stk_dir); [ -n "$D" ] || return
  regs=$(cat $D/allreg 2>/dev/null | tr ',' '\n')
  r20=$(echo "$regs" | grep '0x20\]' | sed 's/.*=0x *//')
  r17=$(echo "$regs" | grep '0x17\]' | sed 's/.*=0x *//')
  echo "parsed: r17=[$r17] r20=[$r20] dir=$D"
  [ "$r17" = "10" ] || echo "17 10" > $D/send
  [ "$r20" = "0" ] || { echo "20 0" > $D/send; LOG "accel INT polarity fixed (0x20 was 0x$r20)"; }
}
fw() {
  for t in iptables ip6tables; do
    $t -C INPUT -p tcp --dport 14035 -j DROP 2>/dev/null || $t -I INPUT -p tcp --dport 14035 -j DROP
  done
}
perms() {
  for f in /sys/class/prj/* /sys/devices/platform/prj343x/sensor_* /sys/devices/platform/prj343x/xyz_data; do
    [ -f "$f" ] || continue
    chown system:system "$f" 2>/dev/null; chmod 0660 "$f" 2>/dev/null
  done
  D=$(stk_dir)
  [ -n "$D" ] && for f in angle_report angle_set direction swipe_xy value sc7a20_reset; do
    [ -f "$D/$f" ] && { chown system:system "$D/$f"; chmod 0660 "$D/$f"; }
  done
}
fix_accel; fw; perms
echo "== verify"
D=$(stk_dir); cat $D/allreg | tr ',' '\n' | grep -E '0x17|0x20'
a=$(grep stk_acc_irq /proc/interrupts | awk '{print $2}'); sleep 5; b=$(grep stk_acc_irq /proc/interrupts | awk '{print $2}'); echo "irq/s=$(( (b-a)/5 ))"
iptables -S INPUT | grep 14035; ip6tables -S INPUT | grep 14035
ls -l /sys/class/prj/speedlevel /sys/devices/platform/prj343x/xyz_data $D/value
echo "xyz (root read): $(cat /sys/devices/platform/prj343x/xyz_data)"
echo "== port 14035 from LAN address (should time out / no prompt):"
timeout 3 nc <projector-ip> 14035 </dev/null | head -c 20 | od -c | head -1
echo "nc exit: $?"
