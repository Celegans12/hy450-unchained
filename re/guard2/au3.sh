#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
r2 -q -e scr.color=0 -e asm.bytes=false -e asm.lines=false -c 'aaa; echo XR-spk_delay; axt @ 0x74a3; echo XR-delayfmt; axt @ 0x560f; echo XR-reset; axt @ 0x7631; echo XR-DL1; axt @ 0x57d0; axt @ 0x47d8; axt @ 0x72e8; axt @ 0x5647; echo XR-offsetfmt; axt @ 0x5a6d; echo XR-setspk; axt @ sym.set_speaker_delay_mixer__int_; echo ==== setspk; pdf @ sym.set_speaker_delay_mixer__int_' $A 2>/dev/null
