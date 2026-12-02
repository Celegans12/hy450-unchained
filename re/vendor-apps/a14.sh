#!/bin/bash
L=~/ota-work/re-display/libsurfaceflinger.so
arm-linux-gnueabi-objdump --version >/dev/null 2>&1 && OD=arm-linux-gnueabi-objdump || OD=$(ls /usr/bin/*objdump* | grep -i arm | head -1)
echo "OD=$OD"
${OD:-objdump} -d -M force-thumb $L 2>/dev/null | grep -nE "#1050|0x41a\b|#0x41a" | head -20
timeout 300 r2 -q -e bin.cache=true -e scr.color=0 -c 'aa; afi @ 0xb25d0~name,size; /ad cmp.*0x41a' $L 2>/dev/null | head -20
