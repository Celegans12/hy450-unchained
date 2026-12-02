#!/bin/bash
# Extract casting app dirs from product_a/system_a and decompile with jadx
W=~/ota-work/casting; mkdir -p $W/apk; cd $W/apk
OUT=<project>/re/casting/raw
ls ~/ota-work/julyx/jadx > $OUT/julyx_jadx.txt
P=~/ota-work/apctv/lp/product_a.img; S=~/ota-work/apctv/lp/system_a.img
for d in AirPlayServer FtDlnaNoUi HanYingH713TVApp_HY USBCastServer htc_cast iOSUsbCastServer; do
  [ -d $d ] || debugfs -R "rdump /app/$d $W/apk" $P 2>/dev/null
done
[ -d MiracastReceiver ] || debugfs -R "rdump /system/app/MiracastReceiver $W/apk" $S 2>/dev/null
find $W/apk -type f -exec ls -l {} \; > $OUT/apk_files.txt
for a in $(find $W/apk -name '*.apk'); do
  n=$(basename $a .apk)
  echo "=== $n" ; aapt dump badging $a 2>/dev/null | grep -E "^package|sdkVersion|native-code|uses-permission" 
  apksigner verify --print-certs $a 2>&1 | grep -E "SHA-256|DN" | head -4
  unzip -l $a | grep -E '\.so$'
done > $OUT/badging.txt
