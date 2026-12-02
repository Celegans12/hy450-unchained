#!/bin/bash
# Broader: every place 0xc004 is placed in the high half, and every 0x8000/0x8034 low half, with neighbours.
W=~/build/h713/.ukv
for f in h616-r20p0 aml-r44p0 rk-g15p0; do
  echo "################ $f  ($(wc -l < $W/$f.dis) lines)"
  echo "movk #0xc004 count: $(grep -cE '#0xc004, lsl #16' $W/$f.dis)   mov #0xc0048000 direct: $(grep -cE '#0xc0048000|#-0x3ffb8000' $W/$f.dis)"
  grep -nE '#0xc004, lsl #16|#-0x3ffb8000|#0xc0048000' $W/$f.dis | head -12 | while IFS=: read n rest; do
    echo "  L$n: $(sed -n "$((n-1))p;${n}p" $W/$f.dis | awk '{$1="";print}' | tr '\n' ';')"
  done
done
