#!/bin/bash
# Offline DTB build check of sun50i-h713-hy450.dts (and the HY310/HY320 trees as controls).
T=~/tools/bsp/h713-dts
A=$T/arch/arm64/boot/dts/allwinner
M=<project>/mods/mainline-hy450/arch/arm64/boot/dts/allwinner
cp $M/sun50i-h713-hy450.dts $A/
INC="-I $T/include -I $HOME/tools/bsp/dtb-inc -I $HOME/kbuild/kdir/include -I $A"
O=<project>/re/newos/out; mkdir -p $O
for b in hy310 hy320 hy450; do
  cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp $INC $A/sun50i-h713-$b.dts -o $O/$b.pp.dts 2> $O/$b.cpp.err \
    || { echo "$b: cpp failed"; grep -m5 -iE "error|fatal" $O/$b.cpp.err; continue; }
  dtc -I dts -O dtb -o $O/sun50i-h713-$b.dtb $O/$b.pp.dts 2> $O/$b.dtc.err && echo "$b: OK $(stat -c %s $O/sun50i-h713-$b.dtb) bytes, $(grep -c Warning $O/$b.dtc.err) warnings" \
    || { echo "$b: dtc failed"; head -5 $O/$b.dtc.err; }
done
