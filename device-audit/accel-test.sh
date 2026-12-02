# Reversible accelerometer experiments (run as root). Restores original values at the end.
D=/sys/class/input/input3/stk83xx
irq() { grep stk_acc_irq /proc/interrupts | awk '{print $2}'; }
busy() { awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat; }
measure() { a=$(irq); set -- $(busy); b0=$1; i0=$2; sleep 15; c=$(irq); set -- $(busy); b1=$1; i1=$2
  echo "   irq/s=$(( (c-a)/15 )) busy=$(( 100*(b1-b0)/((b1-b0)+(i1-i0)) ))% xyz=$(cat /sys/devices/platform/prj343x/xyz_data) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"; }
echo "== registers"; cat $D/allreg; echo
od0=$(cat $D/accel_delay); oe=$(cat $D/accel_enable)
echo "orig: accel_delay=$od0 accel_enable=$oe"
echo "[baseline]"; measure
echo 100000000 > $D/accel_delay; echo "[accel_delay=100ms] -> $(cat $D/accel_delay)"; measure
echo $od0 > $D/accel_delay
echo 0 > $D/accel_enable; echo "[accel_enable=0] -> $(cat $D/accel_enable)"; measure
echo $oe > $D/accel_enable; echo $od0 > $D/accel_delay
echo "[restored] delay=$(cat $D/accel_delay) enable=$(cat $D/accel_enable)"; measure
