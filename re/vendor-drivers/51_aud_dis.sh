#!/bin/bash
# Disassemble an address range of the stock vmlinux: 51_aud_dis.sh <start> <stop> [grep-pattern]
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=$1 --stop-address=$2 $V | tail -n +7 | { if [ -n "$3" ]; then grep -E "$3"; else cat; fi; }
