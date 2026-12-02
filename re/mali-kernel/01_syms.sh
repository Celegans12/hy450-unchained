#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
M=mali_kbase.ko
ls -l $M
arm-linux-gnueabi-readelf -S $M | grep -E 'Name|\.' | awk '{print $2,$3,$6}' | head -60 > $O/01_sections.txt
arm-linux-gnueabi-nm -n $M > $O/01_nm.txt
arm-linux-gnueabi-nm -u $M > $O/01_undef.txt
strings -a $M > $O/01_strings.txt
arm-linux-gnueabi-readelf -p .modinfo $M > $O/01_modinfo.txt
wc -l $O/01_nm.txt $O/01_undef.txt
cat $O/01_modinfo.txt
grep -i -E 'sunxi|sun50|allwinner|aw_|gpu_|chang' $O/01_nm.txt
