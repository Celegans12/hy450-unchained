#!/bin/bash
L=~/ota-work/apctv/lp; W=~/ota-work/re-display/vetc; mkdir -p $W
debugfs -R "rdump /etc $W" $L/vendor_a.img >/dev/null 2>&1
grep -rnE 'Reserve0|bootloader|loadmips|mipsloader|/dev/mips|tvserver|tee|optee|secure' $W --include=*.rc --include='fstab*' | grep -v '^\s*#' | head -40
ls $W/etc/tvconfig 2>/dev/null
ls $W/etc 2>/dev/null | head -80 | tr '\n' ' '
