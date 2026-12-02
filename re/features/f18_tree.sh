#!/bin/bash
T=~/ota-work/tree/july
ls $T/vendor | head; 
B=$(find $T -path "*bin/hw/android.hardware.tv.cec@1.0-service" 2>/dev/null | head -1); echo B=$B
[ -n "$B" ] && { readelf -d $B | grep NEEDED; }
find $T -iname "hdmi_cec*" -o -iname "*cec*.so" 2>/dev/null | head
