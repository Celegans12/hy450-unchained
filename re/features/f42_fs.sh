#!/bin/bash
T=~/ota-work/tree/july
ls $T/system/system/bin $T/vendor/bin 2>/dev/null | grep -i -E "exfat|ntfs|fsck|mkfs|mount" | sort -u
grep -i -E "exfat|ntfs" ~/ota-work/julyx/sysbin.txt 2>/dev/null | head
strings -n 5 $T/system/system/bin/vold 2>/dev/null | grep -i -E "exfat|ntfs|sdfat|texfat|tntfs|ufsd" | sort -u | head -20
