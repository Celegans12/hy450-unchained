irq() { grep stk_acc_irq /proc/interrupts | awk '{print $2}'; }
busy() { awk '/^cpu /{print $2+$3+$4+$6+$7+$8, $5}' /proc/stat; }
measure() { a=$(irq); set -- $(busy); b0=$1; i0=$2; sleep 20; c=$(irq); set -- $(busy); b1=$1; i1=$2
  echo "  irq/s=$(( (c-a)/20 ))  cpu_busy=$(( 100*(b1-b0)/((b1-b0)+(i1-i0)) ))%  temp=$(cat /sys/class/thermal/thermal_zone0/temp)  accel_enable=$(cat /sys/class/input/input3/stk83xx/accel_enable)"; }
echo "auto-rotate setting before: $(settings get system accelerometer_rotation)"
echo "[auto-rotate as is]"; measure
settings put system accelerometer_rotation 0
sleep 3
echo "[auto-rotate OFF]  sensor clients: $(dumpsys sensorservice | grep -c 'WindowOrientationListener |')"; measure
