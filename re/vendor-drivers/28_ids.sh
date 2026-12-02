#!/bin/bash
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
for r in "0xc05d8664 0xc05d869c" "0xc05d869c 0xc05d86d4" "0xc05d871c 0xc05d8764" "0xc05d8620 0xc05d8664"; do set -- $r
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=$1 --stop-address=$2 $V | grep -E "^c0|^ c0" | sed 's/^ *//' | cut -c1-70 | grep -vE "mcount|push"; echo; done
