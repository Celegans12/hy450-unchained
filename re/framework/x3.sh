#!/bin/bash
# rdump flattened APEX dirs of interest
IMG=~/ota-work/apctv/lp/system_a.img
O=~/ota-work/julyx/apex
mkdir -p $O
for a in com.android.adbd com.android.media com.android.media.swcodec com.android.conscrypt com.android.wifi com.android.permission com.android.resolv; do
  [ -d $O/$a ] || debugfs -R "rdump /system/apex/$a $O" $IMG 2>/dev/null
done
find $O -type f | sed "s#$O/##" > <project>/re/framework/x3_apexfiles.txt
wc -l <project>/re/framework/x3_apexfiles.txt
for a in $O/*; do echo "$a: $(cat $a/apex_manifest.json 2>/dev/null | strings | head -3 | tr '\n' ' ')"; done
