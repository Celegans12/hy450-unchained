#!/bin/bash
# Which kernel patches touch the HY320 board DTS and the shared H713 dtsi? Apply them in series order
# onto an empty tree to get the final files (dts files only; read-only on the repo).
R=~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel
W=~/tools/bsp/h713-dts; rm -rf $W; mkdir -p $W; cd $W
n=0; fail=0
while read p; do
  case "$p" in ''|\#*) continue;; esac
  f=$R/$p; [ -f "$f" ] || continue
  if grep -qE '^\+\+\+ b/arch/arm64/boot/dts/allwinner/|^\+\+\+ b/include/dt-bindings/' "$f"; then
    # apply only the dts/dt-bindings hunks
    filterdiff -i '*/arch/arm64/boot/dts/allwinner/*' -i '*/include/dt-bindings/*' "$f" > /tmp/p.diff 2>/dev/null || cp "$f" /tmp/p.diff
    if patch -p1 -s -N --no-backup-if-mismatch -r /dev/null < /tmp/p.diff >/dev/null 2>&1; then n=$((n+1)); else fail=$((fail+1)); echo "FAIL $p"; fi
  fi
done < $R/series
echo "applied $n, failed $fail"
find . -type f | sort | head -40
