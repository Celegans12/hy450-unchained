V=~/ota-work/apctv/lp/vendor_a.img; O=~/ota-work/fanmod; mkdir -p $O
for m in pwm-fan.ko pwm_fan.ko; do debugfs -R "dump /lib/modules/$m $O/$m" $V 2>/dev/null; done
ls -l $O
for m in $O/*.ko; do
  echo "===== $(basename $m): $(modinfo -F description $m 2>/dev/null) | author $(modinfo -F author $m 2>/dev/null) | parm: $(modinfo -F parm $m 2>/dev/null | tr '\n' ';')"
  echo "-- sysfs-ish / interesting strings"
  strings -n 4 $m | grep -iE 'speed|duty|level|policy|temp|rpm|fg|ntc|show|store|sysfs|attr|hwmon|pwm1|thermal|cooling|fan' | grep -vE '^\.|__' | sort -u | head -60
done
echo "== which module is actually loaded? (from vendor init + kernel config)"
grep -E 'CONFIG_SENSORS_PWM_FAN|CONFIG_PWM_FAN|CONFIG_SUNXI_FAN' ~/ota-work/kernel-old/kernel.config
