echo "== keystone / projection props"; getprop | grep -iE 'keystone|screensize|tpry|initangle|zoom|prj_mode|mirror|ceiling|rear|focus|vafocus|anti_shake' | head -40
echo "== display config HAL"; lshal 2>/dev/null | grep -iE 'display.config|tvserver|homlet|disp' | head -10
echo "== sensor/keystone sysfs"; cat /sys/devices/platform/prj343x/sensor_angle /sys/devices/platform/prj343x/sensor_offset 2>&1 | tr '\n' ' '; echo
echo "== settings.global keystone-ish"; settings list global 2>/dev/null | grep -iE 'keystone|zoom|angle|cam|gs|jb|po' | head -20
