. <project>/mods/kernel/env.sh
VM=~/ota-work/apctv/vmx/vmlinux
OD=${CROSS_COMPILE}objdump
d(){ $OD -d --no-show-raw-insn --start-address=0x$1 --stop-address=0x$2 $VM | tail -n +7; }
echo "### fan_id_write"; d c05d8b1c c05d8b80
echo "### bl_id_write"; d c05d8b80 c05d8be4
echo "### fan_id_read"; d c05d8664 c05d869c
echo "### bl_duty_read"; d c05d86d4 c05d871c
echo "### speedlevel_write"; d c05d9508 c05d9640
$OD -d $VM --start-address=0x$( ${CROSS_COMPILE}nm $VM | awk '$3=="__gnu_mcount_nc"{print $1}') 2>/dev/null | sed -n 7,9p
${CROSS_COMPILE}nm $VM | grep -E ' (__gnu_mcount_nc|ftrace_caller|ftrace_regs_caller|__start_mcount_loc|__stop_mcount_loc)$'
