#!/bin/bash
# Unpack HY450 Max Apr-2026 community image super.fex -> trees (read-only on inputs).
set -e
W=~/fwdl/hy450max_mf/work; mkdir -p $W/lp $W/tree; cd $W
python3 -I <project>/device-audit/awimg_list.py ~/fwdl/hy450max_mf/HY450MAX_Root.img > imglist.txt || true
if [ ! -f super.raw ]; then
  if [ "$(xxd -p -l4 ~/fwdl/hy450max_mf/ex/super.fex)" = "3aff26ed" ]; then simg2img ~/fwdl/hy450max_mf/ex/super.fex super.raw; else ln -sf ~/fwdl/hy450max_mf/ex/super.fex super.raw; fi
fi
python3 -I <project>/device-audit/lp_unpack.py super.raw lp | tee lp_list.txt
for f in lp/*.img; do n=$(basename $f .img); [ -s $f ] || continue; mkdir -p tree/$n
  if dump.erofs $f >/dev/null 2>&1; then fsck.erofs --extract=tree/$n $f >/dev/null 2>&1 || true; else debugfs -R "rdump / tree/$n" $f >/dev/null 2>&1 || true; fi; done
du -sh tree/*; cat ~/fwdl/hy450max_mf/ex/sunxi_version.fex
