#!/bin/bash
F=~/ota-work/tree/july/system/system/lib/libsurfaceflinger.so
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; pd 30 @ 0x95f60; echo =====; pd 40 @ 0x9b430' $F 2>/dev/null | grep -v '^\s*$' | head -120
