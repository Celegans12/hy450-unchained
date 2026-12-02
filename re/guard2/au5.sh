#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -c 'aaa; axt @ 0x68cc; axt @ 0x7a4f' $A 2>/dev/null
