#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
O=<project>/re/drivers-misc
V=~/ota-work/apctv/vmx/vmlinux
{
arm-linux-gnueabi-objdump -dr $M/xvatouch.ko
arm-linux-gnueabi-objdump -s -j .data -j .rodata.str1.4 $M/xvatouch.ko
echo "== vmlinux VATOUCH"
strings -a $V | grep -i "vatouch\|hysd" | head
arm-linux-gnueabi-nm $V | grep -i "vatouch\|hysd\|input_emul" | head
} > $O/04_xvatouch_dis.txt 2>&1
