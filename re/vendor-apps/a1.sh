#!/bin/bash
cd ~/ota-work/apctv/lp
for i in system_a product_a vendor_a; do
  echo "== $i"
  debugfs -R "ls -p /" $i.img 2>/dev/null | head -3
done
for d in /system/app /system/priv-app /app /priv-app; do
 for i in system_a product_a; do echo "== $i $d"; debugfs -R "ls $d" $i.img 2>/dev/null | tr -s ' ' '\n' | grep -v '^$' ; done
done
debugfs -R "ls /app" vendor_a.img 2>/dev/null
