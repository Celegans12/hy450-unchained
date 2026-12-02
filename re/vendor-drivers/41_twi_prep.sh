#!/bin/bash
# Prepare twi-sunxi + sunxi-owa decompiles and fetch public sibling sources (read-only use).
set -e
VD=<project>/re/vendor-drivers
bash $VD/29_prep.sh drivers/i2c/busses/twi-sunxi.c > /dev/null 2>&1 || echo "prep twi failed"
bash $VD/29_prep.sh sound/soc/sunxi/sunxi-owa.c > /dev/null 2>&1 || echo "prep owa failed"
ls -la $VD/out/prep/twi-sunxi $VD/out/prep/sunxi-owa
wc -l $VD/out/prep/twi-sunxi/* $VD/out/prep/sunxi-owa/*
if [ ! -d ~/tools/bsp/radxa ]; then
  git clone --depth 1 --filter=blob:none --sparse -b cubie-aiot-v1.4.6 https://github.com/radxa/allwinner-bsp ~/tools/bsp/radxa
fi
cd ~/tools/bsp/radxa
git ls-tree -r --name-only HEAD | grep -iE 'twi|owa' | head -60
ls ~/tools/bsp/gk/sound/soc/sunxi/ | head -80
ls ~/tools/bsp/gk/drivers/i2c/busses/ | grep -i sunxi
