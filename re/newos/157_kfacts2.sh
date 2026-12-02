#!/bin/bash
M=~/build/h713/mainline
T=$(ls -d $M/build/linux-6.18.38-fcb6*/ | head -1)
D=$T/arch/arm64/boot/dts/allwinner
echo "== usb-ish nodes"; grep -hnE "(usb|ehci|ohci|otg)[a-z0-9_-]*@[0-9a-f]+ *\{" $D/sun50i-h713*.dtsi | head -12
echo "== tiny drm h713"; grep -nE -B2 -A12 "h713|H713" $T/drivers/gpu/drm/tiny/Kconfig | head -40
echo "== aic8800 outputs"; ls $M/build/out | grep -i aic; find $M/build -maxdepth 2 -iname '*aic8800*' | head
