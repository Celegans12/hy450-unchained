#!/bin/bash
# Projector in FEL (2026-12-11): identify the SoC and READ the RTC general-purpose registers (0x07090100 + 4n).
# GP2 = 0x5aa5a55a is boot0's "go to FEL" marker (set by our kernel for reboot efex). Read only.
F=~/build/h713/ramtest/out/sunxi-fel
$F -l
$F ver
for n in 0 1 2 3 4 5 6 7; do
  r=$(printf 0x%08x $((0x07090100 + 4 * n)))
  echo "GP$n $r = $($F readl $r)"
done
