#!/bin/bash
# Targeted jadx of Jan-2026 toofifi + AirPlay; grep for LAN control and updater. July jadx reused from ~/ota-work/casting.
W=$HOME/fwdl/hy350max_20260113/work/jadx; mkdir -p $W
T=$HOME/fwdl/hy350max_20260113/work/tree/system_a/system/app
for n in HanYingH713TVApp_HY; do
  [ -d $W/$n ] || $HOME/ota-tools/jadx/bin/jadx -q -j 4 --show-bad-code -d $W/$n $T/$n/$n.apk >/dev/null 2>&1
  echo "$n java files: $(find $W/$n -name '*.java' | wc -l)"
done
