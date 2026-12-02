#!/bin/bash
# APK inventory (path|package|versionCode|versionName|sharedUserId) for Jan-2026 tree and July tree.
O=<project>/re/newfw/out; mkdir -p $O
inv() { # root label
  cd $1; find . -name '*.apk' | sort | while read f; do
    b=$(aapt dump badging "$f" 2>/dev/null | head -1)
    p=$(echo "$b" | grep -o "name='[^']*'" | head -1 | cut -d\' -f2)
    vc=$(echo "$b" | grep -o "versionCode='[^']*'" | cut -d\' -f2)
    vn=$(echo "$b" | grep -o "versionName='[^']*'" | cut -d\' -f2)
    su=$(aapt dump xmltree "$f" AndroidManifest.xml 2>/dev/null | grep -m1 'sharedUserId' | grep -o '"[^"]*"' | tr -d '"')
    echo "$f|$p|$vc|$vn|$su"
  done > $O/apks_$2.txt
}
inv ~/fwdl/hy350max_20260113/work/tree jan26
inv ~/ota-work/tree/july jul25
wc -l $O/apks_*.txt
