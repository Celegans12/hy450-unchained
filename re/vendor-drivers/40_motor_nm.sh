#!/bin/bash
# map globals around motor-control symbols
nm -n ~/ota-work/apctv/vmx/vmlinux | awk '{a=strtonum("0x"$1)} (a>=0xc146afb0 && a<0xc146b100) || (a>=0xc153fc28 && a<0xc153fce0)'
echo ---- dts
grep -n -B3 -A40 'motor-control' ~/ota-work/dt/sunxi.dts | head -80
echo ---- strings
nm -n ~/ota-work/apctv/vmx/vmlinux | grep -i -E '__func__|__FUNCTION__\.32642|motor' | head -60
