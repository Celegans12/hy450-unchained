#!/bin/bash
J=$HOME/fwdl/hy350max_20260113/work/tree; L=$HOME/ota-work/tree/july; T=$(mktemp -d)
echo "== silentsdk/writesn file names"; find $J $L -iname '*silent*' -o -iname '*writesn*' 2>/dev/null | grep -v proc | head
echo "== grep in all apks dex (jan / jul)"
for R in $J $L; do echo "-- $R"; find $R -name '*.apk' | while read a; do rm -rf $T/x; mkdir $T/x; unzip -q -o "$a" 'classes*.dex' -d $T/x 2>/dev/null; h=$(strings -n6 $T/x/*.dex 2>/dev/null | grep -oE 'com\.hotack\.[a-z_.]+|hotack\.writesn[a-z_.]*' | sort -u | tr '\n' ' '); [ -n "$h" ] && echo "$(basename $a): $h"; done; done
rm -rf $T
echo "== july hosts"; cat $L/system/system/etc/hosts
