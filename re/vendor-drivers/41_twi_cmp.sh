#!/bin/bash
# Checkout needed radxa paths and list function start lines of the public candidates.
cd ~/tools/bsp/radxa
git sparse-checkout set drivers/twi drivers/sound/platform/snd_sunxi_owa.c drivers/sound/platform/snd_sunxi_owa.h >/dev/null 2>&1
git sparse-checkout set --no-cone drivers/twi/ drivers/sound/platform/snd_sunxi_owa.c drivers/sound/platform/snd_sunxi_owa.h drivers/sound/platform/snd_sunxi_owa_rx61937.c drivers/sound/platform/snd_sunxi_owa_rx61937.h
ls -la drivers/twi drivers/sound/platform 2>&1
wc -l drivers/twi/twi-sunxi.c ~/tools/bsp/gk/drivers/i2c/busses/i2c-sunxi.c ~/tools/bsp/gk/sound/soc/sunxi/sunxi-spdif.c ~/tools/bsp/gk/sound/soc/sunxi/sunxi-spdif.h
fl() { grep -nE '^(static |)[a-z_].*\b[a-z_0-9]+\(' "$1" | grep -v ';' | sed -E 's/^([0-9]+):.*\b([a-zA-Z_0-9]+)\(.*/\1 \2/' ; }
echo "=== radxa twi"; fl drivers/twi/twi-sunxi.c
echo "=== gk i2c-sunxi"; fl ~/tools/bsp/gk/drivers/i2c/busses/i2c-sunxi.c
echo "=== gk sunxi-spdif"; fl ~/tools/bsp/gk/sound/soc/sunxi/sunxi-spdif.c
echo "=== vendor"
grep -E 'twi-sunxi|sunxi-owa' <project>/re/vendor-drivers/out/vendor_funcs.tsv | sort -t$'\t' -k1,1 -k2,2n | awk -F'\t' '{print $1, $2, $3}'
