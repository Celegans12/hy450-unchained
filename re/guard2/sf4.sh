#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; ii~property; pd 12 @ 0xb2a58; echo ----; /ad/ 0x41a; echo ---- ; afl~onTransact' $F 2>/dev/null | head -80
