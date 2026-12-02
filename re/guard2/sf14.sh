#!/bin/bash
pkill -f 'r2 -q' 2>/dev/null
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -e asm.bits=16 -c 'aa; pd 150 @ 0xc6520' $F 2>/dev/null | grep -E 'str\.|"|blx|cmp|vcvt|vmul|vldr|ldr r[0-9], \[' | head -120
