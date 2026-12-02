# Test: STK8BA53 INT1 polarity active-low (reg 0x20 0x01 -> 0x00), DRDY already off (0x17=0).
D=/sys/class/input/input3/stk83xx
irq() { grep stk_acc_irq /proc/interrupts | awk '{print $2}'; }
busy() { awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat; }
measure() { a=$(irq); set -- $(busy); b0=$1; i0=$2; x0=$(cat /sys/devices/platform/prj343x/xyz_data); sleep 20; c=$(irq); set -- $(busy); b1=$1; i1=$2
  echo "   irq/s=$(( (c-a)/20 )) busy=$(( 100*(b1-b0)/((b1-b0)+(i1-i0)) ))% xyz: $x0 -> $(cat /sys/devices/platform/prj343x/xyz_data) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"; }
echo "20 0" > $D/send
echo "regs: $(cat $D/allreg | tr ',' '\n' | grep -E '0x17|0x20' | tr '\n' ' ')"
echo "[INT active-low, DRDY off]"; measure
echo "[same, 2nd window]"; measure
