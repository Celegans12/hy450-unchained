#!/bin/bash
L=~/ota-work/re-display/libsurfaceflinger.so
timeout 300 r2 -q -e bin.cache=true -e scr.color=0 -c 'aa; pd 14 @ 0xb33b4; pd 30 @ 0xb3500' $L 2>/dev/null | grep -E "bl|blx|add r0|vcvt|vdiv|vmul|0x" | head -60
