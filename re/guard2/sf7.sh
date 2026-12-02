#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
D=~/ota-work/sf.dis
[ -s $D ] || arm-linux-gnueabi-objdump -d $F > $D
grep -n -E 'blx?\s+(0x)?153284' $D | head
echo --- 41a
grep -n -E '#1050|0x41a\b' $D | head -20
