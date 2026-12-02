#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
strings -n 4 $A | grep -iE 'delay|spk_|owa_|audio_config|DelayLine|set_param|=%|lip|avsync|hdmi' | sort -u | head -80
