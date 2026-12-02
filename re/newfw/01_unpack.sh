#!/bin/bash
# Unpack HY350 Max Jan-2026 super.fex (sparse) -> LP partitions -> extracted trees. Read-only on inputs.
set -e
W=~/fwdl/hy350max_20260113/work
mkdir -p $W/lp $W/tree
cd $W
[ -f super.raw ] || simg2img ~/fwdl/hy350max_20260113/ex/super.fex super.raw
python3 -I <project>/device-audit/lp_unpack.py super.raw lp | tee lp_list.txt
for f in lp/*.img; do
  n=$(basename $f .img); [ -s $f ] || continue
  t=$(file -b $f | cut -c1-60); echo "$n: $t"
  mkdir -p tree/$n
  if dump.erofs $f >/dev/null 2>&1; then fsck.erofs --extract=tree/$n $f >/dev/null 2>&1 || echo "  erofs extract warnings $n"
  else debugfs -R "rdump / tree/$n" $f >/dev/null 2>&1 || echo "  debugfs warnings $n"; fi
done
du -sh tree/*
