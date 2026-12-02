#!/bin/bash
T=~/ota-work/tree/july/vendor/etc/tvconfig
grep -n -i -E "videolatency|pc_mode|smart_picture|hdr" $T/*.xml $T/*.ini $T/*.json 2>/dev/null | head -20
cat $T/portmap.cfg 2>/dev/null | head -30
grep -i -E "cec|arc|wake|power|standby|source|hdmi" $T/tv_default.json | head -30
