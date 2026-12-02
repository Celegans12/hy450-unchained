#!/bin/bash
# Disassemble stock vmlinux functions by name: 53_soc_dis.sh func1 [func2 ...]
. <project>/mods/kernel/env.sh
V=~/ota-work/apctv/vmx/vmlinux
for f in "$@"; do
  read a s < <(${CROSS_COMPILE}nm -S $V | awk -v n="$f" '$4==n{print $1, $2; exit}')
  [ -z "$a" ] && { echo "== $f: not found"; continue; }
  e=$(printf "%x" $((0x$a + 0x$s)))
  echo "== $f @ $a size $s"
  ${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0x$a --stop-address=0x$e $V | tail -n +7
done
