#!/bin/bash
T=~/ota-work/tree/july/vendor
L=$T/lib/hw/audio.primary.ares.so; ls -la $L
strings -n 4 $L | grep -E "^[a-z_]+(=|$)" | grep -E "_" | grep -i -E "geq|peq|avc|surround|balance|audio_mode|delay|owa|spdif|arc|hdmi|out_|passthrough|raw|drc|bass|treble|virtual|dap|mute|headphone|hp|usb|bt|sink|source|earc|dts|ac3|eac3|bypass" | sort -u | head -80
