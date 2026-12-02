V=~/ota-work/apctv/vmx/vmlinux
echo "== candidate strings"
strings -n 3 $V | grep -E '^(fan[a-z_0-9%]*|speedlevel|fan_ctrl|fanctrl|sunxi_fan|fan_class|pwm-fan)$' | sort -u
echo "== disassemble pwm_fan_probe for class/device creation calls"
arm-linux-gnueabi-objdump -d --start-address=0x$(nm $V | awk '/ pwm_fan_probe$/{print $1}') --stop-address=$(printf '0x%x' $((0x$(nm $V | awk '/ pwm_fan_probe$/{print $1}') + 0x800))) $V 2>/dev/null | grep -E 'bl\s' | grep -oE '<[a-z_0-9]+>' | sort | uniq -c | sort -rn | head -30
echo "== attribute tables referencing fan_*_read"
nm $V | grep -iE 'dev_attr_fan|fan_attr|fan_attribute|fan_group|fan_class' | head
