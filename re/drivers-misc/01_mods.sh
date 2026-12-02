#!/bin/bash
# Module overview: modinfo, symbols, strings, sysfs attrs
M=~/ota-work/vendorlibs/lib/modules
O=<project>/re/drivers-misc
ls -la $M > $O/01_modlist.txt
for k in gslX680new xvatouch init-input stk3x1x hall_sensor gspca_main logger incrementalfs; do
  f=$M/$k.ko
  {
  echo "=================== $k"
  ls -la $f
  arm-linux-gnueabi-readelf -p .modinfo $f 2>/dev/null
  echo "--- defined syms"
  arm-linux-gnueabi-nm $f | grep -v ' U ' 
  echo "--- undefined"
  arm-linux-gnueabi-nm -u $f | tr '\n' ' '
  echo
  echo "--- strings"
  strings -n 4 $f | grep -v '^\.' | head -400
  } > $O/01_$k.txt
done
