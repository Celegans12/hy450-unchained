#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt @ 0x153280; echo ---get; axt @ 0x151fe4; echo; /ad/ cmp.*0x41a; /ad/ 0x41a' $F 2>/dev/null | head -60
