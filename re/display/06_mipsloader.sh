#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/display/out
OD=$(which aarch64-linux-gnu-objdump || which objdump)
for s in mipsloader_ioctl mipsloader_panelparam_show mipsloader_info_show mipsloader_probe mipsloader_mmap; do
 l=$(grep -E " $s\$" $O/vmlinux_nm.txt | head -1); a=0x${l%% *}
 echo "=== $s $a"
 $OD -d --no-show-raw-insn --start-address=$a --stop-address=$(printf '0x%x' $((a+0x400))) $V | grep -vE '^$' | awk 'NR>6' | sed -n '1,400p' | grep -E 'cmp|mov.*#0x|bl\s|ret' | head -60
done
echo === DT
grep -n -iE -A25 'mipsloader|msgbox@' ~/ota-work/dt/sunxi.dts | head -80
echo === strings in kernel
strings -n 6 $V | grep -iE 'mipsloader|mips_|display\.bin|database\.TSE|\.TSE|panelparam|LogoRegData|panel_config' | sort -u | head -60
