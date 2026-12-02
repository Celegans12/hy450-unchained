#!/bin/bash
B=~/ota-work/wifibins/_bin_hw_wireless_hwinfo
for o in 0xbb9 0xdc0 0x9eb 0xd0b 0xdb6 0xc00 0xd27 0x9e2 0xd4a; do printf "%s=" $o; dd if=$B bs=1 skip=$((o)) count=24 2>/dev/null | tr '\0' '\n' | head -1; done
