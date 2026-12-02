#!/bin/bash
# Callers of the VERSION_CHECK wrapper; show the code that fills the {u16 major, u16 minor} argument.
W=~/build/h713/.ukv
for a in h616-r20p0:51e274 aml-r44p0:6dd040 rk-g15p0:1c136e0; do
  f=${a%%:*}; ad=${a##*:}; echo "################ $f wrapper 0x$ad"
  grep -nE "bl\s+0x$ad( |$)" $W/$f.dis | head -4 | while IFS=: read n rest; do
    echo "--- caller line $n"; sed -n "$((n-22)),$((n+12))p" $W/$f.dis | cut -c1-100
  done
done
