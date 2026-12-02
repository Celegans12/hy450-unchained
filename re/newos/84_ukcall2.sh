#!/bin/bash
# One level up: callers of the "check version" function, where the requested {major,minor} constant is built.
W=~/build/h713/.ukv
for a in h616-r20p0:51edd0 aml-r44p0:6ddb40 rk-g15p0:1c14140; do
  f=${a%%:*}; ad=${a##*:}; echo "################ $f fn 0x$ad"
  grep -nE "bl\s+0x$ad( |$)" $W/$f.dis | head -3 | while IFS=: read n rest; do
    echo "--- caller line $n"; sed -n "$((n-16)),$((n+1))p" $W/$f.dis | cut -c1-100
  done
  echo "constants 0x..000b (major 11 in low half):"; grep -oE '#0x[0-9a-f]{1,2}000b\b' $W/$f.dis | sort | uniq -c | head
done
