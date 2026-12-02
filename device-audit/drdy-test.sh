# Test: disable STK8BA53 data-ready interrupt (reg 0x17 0x10 -> 0x00). Restore with "17 10".
D=/sys/class/input/input3/stk83xx
irq() { grep stk_acc_irq /proc/interrupts | awk '{print $2}'; }
busy() { awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat; }
measure() { a=$(irq); set -- $(busy); b0=$1; i0=$2; x0=$(cat /sys/devices/platform/prj343x/xyz_data); sleep 20; c=$(irq); set -- $(busy); b1=$1; i1=$2
  echo "   irq/s=$(( (c-a)/20 )) busy=$(( 100*(b1-b0)/((b1-b0)+(i1-i0)) ))% xyz: $x0 -> $(cat /sys/devices/platform/prj343x/xyz_data) value=$(cat $D/value) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"; }
echo "[before]"; measure
echo "17 0" > $D/send
echo "reg 0x17 now: $(cat $D/allreg | tr ',' '\n' | grep '0x17')"
echo "[DRDY interrupt off]"; measure
echo "[DRDY off, 2nd window]"; measure
