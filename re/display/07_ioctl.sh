#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/display/out
file $V
OD=$(ls /usr/bin/arm-linux-gnueabi*-objdump /usr/bin/arm-none-eabi-objdump 2>/dev/null | head -1); echo $OD
for s in mipsloader_ioctl mipsloader_mmap mipsloader_panelparam_show; do
 l=$(grep -E " $s\$" $O/vmlinux_nm.txt | head -1); a=0x${l%% *}
 echo "=== $s $a"
 $OD -d --start-address=$a --stop-address=$(printf '0x%x' $((a+0x300))) $V | grep -E 'cmp|movw|movt|ldr.*pc|bl\s' | head -50
done
strings -n 4 $V | grep -E 'MIPS_LOADER_IOC|ctrl_cmd|tvtop|tvdisp' | head
