VM=~/ota-work/apctv/vmx/vmlinux; OD=arm-linux-gnueabi-objdump
echo "### fan2_power_write"; $OD -d --no-show-raw-insn --start-address=0xc05d8c78 --stop-address=0xc05d8d04 $VM | tail -n +7
echo "### callers of kernel_power_off in pwm_fan area"
$OD -d --no-show-raw-insn --start-address=0xc05d7000 --stop-address=0xc05da000 $VM | awk '/^c0[0-9a-f]+ </{fn=$2} /kernel_power_off|orderly_poweroff/{print fn, $0}'
