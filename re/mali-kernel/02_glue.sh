#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
M=mali_kbase.ko
arm-linux-gnueabi-objdump -dr --start-address=0x282c4 --stop-address=0x29400 $M > $O/02_glue_dis.txt
sed -n 940,975p $O/01_strings.txt
# rodata.str offsets for glue
arm-linux-gnueabi-readelf -S $M | grep -n str
