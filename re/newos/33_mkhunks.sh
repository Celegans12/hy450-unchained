#!/bin/bash
# Show every Makefile hunk the kernel series makes to arch/arm64/boot/dts/allwinner/Makefile, in series order.
cd ~/build/h713/mainline/patches/kernel
while read p; do
  case "$p" in ''|\#*) continue;; esac
  [ -f "$p" ] || continue
  if grep -q 'b/arch/arm64/boot/dts/allwinner/Makefile' "$p"; then
    echo "== $p"
    awk '/\+\+\+ b\/arch\/arm64\/boot\/dts\/allwinner\/Makefile/{f=1;next} f&&/^(diff|--- )/{f=0} f' "$p" | grep -E "^[ +-]dtb|^@@"
  fi
done < series
