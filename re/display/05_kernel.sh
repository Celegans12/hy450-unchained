#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/display/out
nm $V > $O/vmlinux_nm.txt 2>/dev/null || aarch64-linux-gnu-nm $V > $O/vmlinux_nm.txt
wc -l $O/vmlinux_nm.txt
echo ---mips; grep -iE 'mips|tvtop|msgbox|keyston|warp|ge2d|tvdisp|cpucomm|trid|tse_' $O/vmlinux_nm.txt | awk '{print $3}' | grep -vE '^__ksymtab|^__kstrtab|^__kcrctab' | sort -u | head -150
