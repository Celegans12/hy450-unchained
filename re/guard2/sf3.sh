#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt @ 0x0005440f; axt @ 0x00059c04; axt @ 0x00059782; axt @ sym.imp.property_set; axt @ sym.imp.getKeyStoneMatrix_float' $F 2>/dev/null | head -60
