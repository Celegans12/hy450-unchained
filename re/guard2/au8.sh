#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -e asm.bits=16 -c 'aaa; e asm.bits=16; pd 60 @ 0xb1b0; echo =====; pd 50 @ 0xc3d8' $A 2>/dev/null
