VM=~/ota-work/apctv/vmx/vmlinux; OD=arm-linux-gnueabi-objdump
S=$(arm-linux-gnueabi-nm -n $VM | awk '$3=="fan_io_status_read"{print $1}'); E=$(arm-linux-gnueabi-nm -n $VM | awk -v s=$S 'f{print $1; exit} $1==s{f=1}')
$OD -d --no-show-raw-insn --start-address=0x$S --stop-address=0x$E $VM | tail -n +7 | grep -nE "#500|#0x1f4|0x1f4|kernel_power_off|printk|cmp|b(eq|ne|ls|hi|gt|le|lt|ge) |ldr.*#(4|5)[0-9][0-9]\]|\.word" | head -60
