#!/bin/bash
# List every function (incl. inlined-only) declared in twi-sunxi.c / sunxi-owa.c, plus __func__ strings used.
R=<project>/re/vendor-drivers
V=~/ota-work/apctv/vmx/vmlinux
for f in drivers/i2c/busses/twi-sunxi.c sound/soc/sunxi/sunxi-owa.c; do
  echo "=== $f"
  gdb -q -batch -nx -ex "set width 0" -ex "info functions ." $V 2>/dev/null \
   | awk -v f="/$f:" 'index($0,"File ")==1{on=index($0,f)>0;next} on' | sort -n
done
echo "=== __func__ symbols near twi"
nm -n $V | awk '$1>="c120a000" && $1<="c120c800"' | grep -E "__func__\.4[4-5][0-9]{3}" > /tmp/twi_func.txt
for a in $(awk '{print $1}' /tmp/twi_func.txt); do n=$(grep "^$a" /tmp/twi_func.txt | awk '{print $3}' | head -1); echo "$n $(python3 -I $R/27_strs.py $a | cut -d' ' -f2-)"; done
nm -n $V | grep -E " __func__\.(44381|44455|44473|44751|44730|44889|44915|44921|44932|44951|44870|44876|44693|44583|44200)$"
grep -n "__func__\.[0-9]*" $R/out/prep/twi-sunxi/compact.c | grep -oE "__func__\.[0-9]+" | sort -u | tr '\n' ' '
