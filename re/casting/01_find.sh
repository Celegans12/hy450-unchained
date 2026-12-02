#!/bin/bash
# Locate casting APKs in julyx and in the July images
OUT=<project>/re/casting/raw; mkdir -p $OUT
ls -la ~/ota-work/julyx 2>&1 | head -50 > $OUT/julyx_ls.txt
find ~/ota-work/julyx -iname '*.apk' 2>/dev/null | grep -i -E 'airplay|toofifi|huawei|dlna|usbcast|mphotool|HanYing|cast|connection' >> $OUT/julyx_ls.txt
for img in system_a vendor_a product_a; do
  f=~/ota-work/apctv/lp/$img.img
  for d in /app /priv-app /system/app /system/priv-app; do
    echo "== $img $d"; debugfs -R "ls -l $d" $f 2>/dev/null | awk '{print $NF}'
  done
done > $OUT/image_dirs.txt
which jadx aapt aapt2 apkanalyzer r2 arm-linux-gnueabi-readelf apksigner keytool > $OUT/tools.txt 2>&1
ls ~/ota-tools >> $OUT/tools.txt
