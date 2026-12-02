#!/bin/bash
# Show every allocation call in pwm_fan_probe with the 4 instructions before it (to read size args).
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0xc05d9738 --stop-address=0xc05db32c $V \
 | grep -B5 -E "bl\s+c[0-9a-f]+ <(devm_kmalloc|__kmalloc|kmalloc_array|devm_kmalloc_array|kmem_cache_alloc)" | sed 's/^ *//' | cut -c1-90
echo "== helper"; ${CROSS_COMPILE}objdump -d --no-show-raw-insn $V --start-address=0xc05d8f38 --stop-address=0xc05d8f84 | grep -E "^c0" | sed 's/^ *//' | cut -c1-90
${CROSS_COMPILE}nm $V | grep -E " (devm_kmalloc_array|kmalloc_array)" | head
