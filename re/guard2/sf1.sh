#!/bin/bash
T=~/ota-work/tree/july
ls $T | head; find $T -name 'libsurfaceflinger.so' -o -name 'surfaceflinger' -o -name 'audio.primary.ares.so' -o -name 'libkeystone.so' 2>/dev/null
for f in $(find $T -name 'libsurfaceflinger.so'); do file $f; arm-linux-gnueabi-objdump -T $f 2>/dev/null| grep -iE 'property_set|property_get|SetProperty|GetProperty|saveKeystone|getKeyStone' ; aarch64-linux-gnu-objdump -T $f 2>/dev/null| grep -iE 'property_set|property_get|SetProperty|GetProperty|saveKeystone|getKeyStone'; done
which arm-linux-gnueabi-objdump aarch64-linux-gnu-objdump r2 gdb-multiarch llvm-objdump 2>/dev/null
