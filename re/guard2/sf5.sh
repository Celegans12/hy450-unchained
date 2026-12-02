#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt @ 0x00153284; echo ---; axt @ 0x000589ae; axt @ 0x0004e962; axt @ 0x0005b36b; echo ---; afl~SurfaceFlinger::onTransact' $F 2>/dev/null | head -60
