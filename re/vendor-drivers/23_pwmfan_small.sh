#!/bin/bash
# Disassemble the tiny/tail-call pwm_fan functions Ghidra could not render.
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
d() { ${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=$1 --stop-address=$2 $V | grep -E "^c0|^ c0" | sed 's/^ *//' | cut -c1-110; echo; }
echo "== fan_gpios_read / fan_policy_write / pwm_fan_shutdown / bl_update_status start"; d 0xc05d7eb0 0xc05d7ee0
echo "== bl_duty_read"; d 0xc05d86d4 0xc05d871c
echo "== fan_mode_read"; d 0xc05d85e8 0xc05d8620
echo "== lcdtemp_read"; d 0xc05d8f2c 0xc05d8f40
echo "== get_temp_data"; d 0xc05db970 0xc05db9a0
