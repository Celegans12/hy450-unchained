#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -c 'aaa; aae; echo save; axt @ sym.save_speaker_delay_int__int_; echo getoff; axt @ sym.get_speaker_delay_offset_int_; echo get; axt @ sym.get_speaker_delay_int_; echo spk; axt @ 0x74a3; echo setparam; axt @ 0x68cc; echo setspk; axt @ sym.set_speaker_delay_mixer__int_' $A 2>/dev/null
