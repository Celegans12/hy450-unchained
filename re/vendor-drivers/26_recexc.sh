#!/bin/bash
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0xc05d87a4 --stop-address=0xc05d8900 $V | grep -E "^c0" | sed 's/^ *//' | cut -c1-80 | sed -n 1,95p
