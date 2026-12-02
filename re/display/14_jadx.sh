#!/bin/bash
W=~/ota-work/re-display; cd $W
J=$(find ~/ota-work/jadx -name jadx -type f | head -1); echo $J
[ -d mcos ] || $J -d mcos --no-res -j 4 MagcubicOS.apk >/dev/null 2>&1
grep -rlE 'Correction|keystone' mcos/sources | grep -v '/android/' | head -20
