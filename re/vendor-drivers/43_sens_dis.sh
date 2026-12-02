#!/bin/bash
# Disassemble named functions from the stock vmlinux: 43_sens_dis.sh func1 func2 ...
. <project>/mods/kernel/env.sh
V=~/ota-work/apctv/vmx/vmlinux
for f in "$@"; do
  read a sz <<<$(nm -S $V | awk -v f="$f" '$4==f{print $1, $2; exit}')
  [ -z "$a" ] && { echo "no $f"; continue; }
  s=$((16#$a)); e=$((s + 16#$sz))
  echo "==== $f"
  ${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=$s --stop-address=$e $V | tail -n +8
done
