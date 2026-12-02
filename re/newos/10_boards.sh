#!/bin/bash
# Survey how the mainline H713 project defines boards.
R=~/fwdl/repos/allwinner-h713-linux
cd $R; git log -1 --format='%h %cd'
sed -n 1,120p boards/README.md
echo "== hy310 / hy320 profile files"; ls -la boards/hy310 boards/hy320
for f in boards/hy320/*; do echo "---- $f"; head -60 "$f"; done
echo "== dts files in the patch series"; grep -l "dts" mainline/patches/kernel/series 2>/dev/null; ls mainline/patches/kernel | grep -iE "dts|hy320|hy310" | head -40
