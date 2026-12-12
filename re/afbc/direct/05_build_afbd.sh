#!/bin/bash
set -e
. <project>/re/afbc/direct/env.sh
cd $W
rm -rf afbd afbd-base; mkdir afbd afbd-base
cp $K/drivers/gpu/drm/tiny/sun50i-h713-afbd.c afbd-base/
cp afbd-base/sun50i-h713-afbd.c afbd/
python3 $R/04_afbd_edit.py $W/afbd
echo 'obj-m += sun50i-h713-afbd.o' > afbd/Makefile
podman exec h713-build bash -c "make -C /work/mainline/build/$(basename $K) ARCH=arm64 LLVM=1 M=/work/afbc-direct/afbd modules" 2>&1 | grep -v "^  CC\|Entering\|Leaving"
cp afbd/sun50i-h713-afbd.ko $R/afbc-afbd-0941.ko
modinfo $R/afbc-afbd-0941.ko | grep -E "vermagic|parm" 
