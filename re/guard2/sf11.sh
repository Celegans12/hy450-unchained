#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
readelf -r $F | grep -E 'property_set|property_get$|property_get_int32'
r2 -q -e scr.color=0 -e asm.bytes=false -c 'pd 8 @ 0x153278' $F 2>/dev/null
