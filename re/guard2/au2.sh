#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
file $A
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; afl~delay; afl~param; echo; izz~delay; izz~DelayLine' $A 2>/dev/null
