#!/bin/bash
# usage: 50_clk_dis.sh func [func...]  -> disassembly of stock vmlinux functions with literal pool symbolized
. <project>/mods/kernel/env.sh
V=~/ota-work/apctv/vmx/vmlinux
for f in "$@"; do
  read a s <<<$(${CROSS_COMPILE}nm -S $V | awk -v f=$f '$4==f{print $1, $2}')
  [ -z "$a" ] && { echo "no $f"; continue; }
  e=$(printf '%x' $((0x$a + 0x$s)))
  echo "=== $f $a size $s"
  ${CROSS_COMPILE}objdump -d --no-show-raw-insn --start-address=0x$a --stop-address=0x$e $V | tail -n +7 | while IFS= read -r l; do
    if [[ $l =~ \.word[[:space:]]+0x([0-9a-f]+) ]]; then w=${BASH_REMATCH[1]}
      n=$(awk -v w=$w 'BEGIN{x=strtonum("0x" w)} {a=strtonum("0x"$1); if(a<=x && x<a+256 && $NF!~/^\$/){best=$NF; off=x-a}} END{if(best!="") printf "%s+%d", best, off}' <(${CROSS_COMPILE}nm $V | awk -v w=$w 'BEGIN{x=strtonum("0x" w)} {a=strtonum("0x"$1); if(a<=x && x-a<256) print}'))
      echo "$l    ; $n"
    else echo "$l"; fi
  done
done
