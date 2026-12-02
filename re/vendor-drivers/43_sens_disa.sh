#!/bin/bash
# Disassemble an address range of the stock vmlinux: 43_sens_disa.sh START END (hex, no 0x)
. <project>/mods/kernel/env.sh
V=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0x$1 --stop-address=0x$2 $V | tail -n +8
