#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
M=mali_kbase.ko
d(){ arm-linux-gnueabi-objdump -dr --start-address=$1 --stop-address=$2 $M > /tmp/d.txt; python3 $O/annot.py $M /tmp/d.txt | grep -v mcount | sed -E 's/^ +([0-9a-f]+):\t[0-9a-f]+ \t/\1 /'; }
d 0x28fe8 0x294c0 > $O/04_simplepm.txt
arm-linux-gnueabi-objdump -s -j .data --start-address=0x58 --stop-address=0x60 $M
arm-linux-gnueabi-objdump -r -j .data $M | awk '$1>="00000058" && $1<="0000005c"'
python3 - <<'P'
d=open('mali_kbase.ko','rb').read()
import re
# find .rodata.str1.1 at file off 0x3c914
for off in (0x5ca1,0x5cab):
    b=0x3c914+off; print(hex(off), d[b:d.index(b'\0',b)])
P
