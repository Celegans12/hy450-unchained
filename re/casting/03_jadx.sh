#!/bin/bash
# Decompile each casting APK with jadx; dump manifest xmltree and signing certs
W=~/ota-work/casting; OUT=<project>/re/casting/raw
mkdir -p $W/jadx $OUT/manifest
for a in $(find $W/apk -name '*.apk'); do
  n=$(basename $a .apk)
  aapt dump xmltree $a AndroidManifest.xml > $OUT/manifest/$n.xmltree.txt 2>&1
  { apksigner verify -v --print-certs $a 2>&1 | head -20; keytool -printcert -jarfile $a 2>&1 | grep -E "Owner|SHA256" | head -3; } > $OUT/manifest/$n.cert.txt
  [ -d $W/jadx/$n ] || ~/ota-tools/jadx/bin/jadx -q -j 4 --show-bad-code -d $W/jadx/$n $a > /dev/null 2>&1
  echo "$n $(find $W/jadx/$n -name '*.java' | wc -l)"
done > $OUT/jadx_counts.txt
