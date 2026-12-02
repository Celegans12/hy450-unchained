#!/bin/bash
# Compile-test the reconstructed twi-sunxi.c and sunxi-owa.c against the stock kit (CRC check).
R=<project>/re/vendor-drivers
echo "===== twi"
bash $R/30_buildtest.sh twi drivers/i2c/busses/twi-sunxi.c
echo "===== owa"
bash $R/30_buildtest.sh owa sound/soc/sunxi/sunxi-owa.c
