#!/bin/bash
L=~/ota-work/re-display/libsurfaceflinger.so
arm-linux-gnueabi-objdump -d --start-address=0xb25d0 --stop-address=0xb2ea0 $L | grep -E "bl|blx" | sed 's/^ *//' | awk '{$2="";print}' | sort | uniq -c | sort -rn | head -20
echo ---
arm-linux-gnueabi-objdump -d --start-address=0xb2a50 --stop-address=0xb2a90 $L
echo --- callers of b25d0
arm-linux-gnueabi-objdump -d $L | grep -E "bl.*b25d0|b25d1" | head
arm-linux-gnueabi-objdump -R $L | grep -i "property" | head
