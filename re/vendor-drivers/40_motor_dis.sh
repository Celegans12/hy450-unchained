#!/bin/bash
. <project>/mods/kernel/env.sh >/dev/null 2>&1
O=<project>/re/vendor-drivers/out/prep/motor-control/motor.dis
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0xc05d5c1c --stop-address=0xc05d7e30 ~/ota-work/apctv/vmx/vmlinux > $O
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0xc133b948 --stop-address=0xc133b9f0 ~/ota-work/apctv/vmx/vmlinux >> $O
wc -l $O
# printk strings used in the functions
for a in "$@"; do python3 -I <project>/re/vendor-drivers/27_strs.py $a; done
