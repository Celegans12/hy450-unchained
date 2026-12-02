#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -c 'aaa; izz~adev_set_parameters; ii~delay; afl~speaker_delay' $A 2>/dev/null
