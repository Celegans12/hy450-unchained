#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
M=mali_kbase.ko
d(){ arm-linux-gnueabi-objdump -dr --start-address=$1 --stop-address=$2 $M > /tmp/d.txt; python3 $O/annot.py $M /tmp/d.txt | grep -v mcount | sed -E 's/^ +([0-9a-f]+):\t[0-9a-f]+ \t/\1 /'; }
{ d 0x27df0 0x27f00; } > $O/04_show.txt
{ d 0x1ea00 0x1f5e8; } > $O/04_probe.txt
{ d 0x1e5b0 0x1ea00; } > $O/04_remove.txt
{ d 0x35864 0x36500; } > $O/04_devfreq.txt
{ d 0x1f8fc 0x1f9a8; } > $O/04_backend_devfreq.txt
{ d 0x28fe8 0x29400; } > $O/04_simplepm.txt
# data dump of sunxi section
arm-linux-gnueabi-objdump -r -j .data $M | awk '$1>="00000200" && $1<="00000330"' > $O/04_data_relocs.txt
arm-linux-gnueabi-objdump -s -j .data $M | sed -n '/ 0200 /,/ 0340 /p' >> $O/04_data_relocs.txt
arm-linux-gnueabi-objdump -t $M | grep -E '\.data' | sort | awk '$1>="00000200" && $1<="00000330"' >> $O/04_data_relocs.txt
arm-linux-gnueabi-objdump -r -j .rodata $M | awk '$1>="00005460" && $1<="00005600"' >> $O/04_data_relocs.txt
wc -l $O/04_*.txt
