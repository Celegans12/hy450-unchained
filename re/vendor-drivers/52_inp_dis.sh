#!/bin/bash
# usage: 52_inp_dis.sh start_hex end_hex
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0x$1 --stop-address=0x$2 $V | tail -n +7
