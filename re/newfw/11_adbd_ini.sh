#!/bin/bash
J=$HOME/fwdl/hy350max_20260113/work/tree; L=$HOME/ota-work/tree/july
A=$J/system_a/system/apex/com.android.adbd
echo "== adbd apex dir"; ls -la $A $A/bin
for b in $A/bin/adbd; do strings -n 6 $b | grep -iE 'hotack|adb.root' ; done
echo "== july adbd"; for b in $(find $HOME/ota-work/julyx/apex -name adbd -type f); do echo $b; strings -n6 $b | grep -iE 'hotack|adb.root'; done
echo "== ini names anywhere in jan (incl. oem/vendor/product)"
find $J -iname '*.ini' | sed "s|$J/||" | sort
echo "== ini path strings in jan framework dex"
strings -n 6 $HOME/fwdl/hy350max_20260113/work/fw/jan/*/*.dex | grep -E '\.ini' | sort -u
echo "== ini path strings in jul framework dex"
strings -n 6 $HOME/fwdl/hy350max_20260113/work/fw/jul/*/*.dex | grep -E '\.ini' | sort -u
