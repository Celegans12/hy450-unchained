#!/bin/bash
L=~/ota-work/apctv/lp
W=~/ota-work/re-display; cd $W
for img in system_a vendor_a product_a; do
  for d in /lib /lib64 /system/lib /system/lib64 /system_ext/lib; do
    debugfs -R "ls -l $d" $L/$img.img 2>/dev/null | grep -i keyst | sed "s#^#$img$d: #"
  done
done
debugfs -R "dump /system/lib/libkeystone.so $W/libkeystone.so" $L/system_a.img 2>/dev/null
debugfs -R "dump /lib/libkeystone.so $W/libkeystone_v.so" $L/vendor_a.img 2>/dev/null
ls -la $W/libkeystone*.so
for f in $W/libkeystone*.so; do echo "== $f"; strings -n 4 $f | grep -vE '^\.|^_ZN?St|^__' | head -150; done
echo "== SF context"
strings -n 4 libsurfaceflinger.so | grep -iE -B3 -A3 'keystone' | head -60
