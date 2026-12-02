#!/bin/bash
# size of the reconstructed CCU init functions (built with MODULE undefined) vs stock
R=<project>/re/vendor-drivers; G=~/tools/bsp/gk
. <project>/mods/kernel/env.sh
for f in ccu-sun50iw12 ccu-sun50iw12-r; do
  bash $R/50_clk_dump.sh build sz $R/src-reconstructed/drivers/clk/sunxi-ng/$f.c $G/drivers/clk/sunxi-ng >/dev/null
  ${CROSS_COMPILE}nm -S $KB/build/src-sz/${f}_sz.o | grep -E " of_sun50iw12"
done
${CROSS_COMPILE}nm -S ~/ota-work/apctv/vmx/vmlinux | grep -E " of_sun50iw12(_r)?_ccu_init$"
