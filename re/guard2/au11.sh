#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -c 'aaa; e asm.bits=16; pd 1 @ 0xb1e8; pd 1 @ 0xa44c; pd 1 @ 0xbd0e; izz~audio_config; izz~TridentALSA; izz~snd' $A 2>/dev/null
