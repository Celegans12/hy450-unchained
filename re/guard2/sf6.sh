#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
arm-linux-gnueabi-objdump -T $F | grep -i -E 'onTransact|property_set' 
arm-linux-gnueabi-objdump -d $F | grep -E 'bl?x?\s+[0-9a-f]+ <property_set' | head
arm-linux-gnueabi-objdump -d -j .plt $F | grep -B1 -A3 property_set | head -20
