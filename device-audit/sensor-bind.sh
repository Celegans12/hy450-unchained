#!/system/bin/sh
# Read-only: which accelerometer drivers are bound on i2c-1, and their sysfs permissions.
for d in kxtj3 lsm6dsr lsm6dsv icm4260x stk83xx stk8xxx; do
  [ -d /sys/bus/i2c/drivers/$d ] && echo "driver $d: $(ls /sys/bus/i2c/drivers/$d | grep -E '^[0-9]-' | tr '\n' ' ')"
done
echo "== i2c-1 devices"; for x in /sys/bus/i2c/devices/1-*; do echo "$(basename $x) name=$(cat $x/name) driver=$(basename $(readlink $x/driver) 2>/dev/null)"; done
echo "== input devices"; grep -E "Name=" /proc/bus/input/devices
echo "== world-writable sensor attrs"; ls -l /sys/bus/i2c/devices/1-*/ 2>/dev/null | grep -E "rw-rw-rw|rwxrwxrwx" | head
echo "== /oem sensor files"; ls -l /oem/sensor_calib /oem/gsensor_data 2>&1
