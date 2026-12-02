#!/bin/bash
O=<project>/re/secure
V=~/ota-work/apctv/vmx/vmlinux
cd $O
arm-linux-gnueabi-objdump -d --start-address=0xc0570400 --stop-address=0xc0571600 $V > kern_sunxi_efuse.dis
grep -E "bl\s|\.word" kern_sunxi_efuse.dis | grep -v mcount | awk '{$1=$1};1' | sort | uniq -c | sort -rn | head -40
strings -n 4 $V | grep -i -E "^sid_efuse|^sunxi_efuse|efuse_|/dev/.*efuse|sid-efuse" | head -20
grep -a -o -E "sunxi_efuse[a-z_]*" $V | sort | uniq -c
