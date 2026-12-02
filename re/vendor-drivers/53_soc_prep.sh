#!/bin/bash
R=<project>/re/vendor-drivers
for f in drivers/thermal/sunxi_thermal.c drivers/cpufreq/sun50i-cpufreq-nvmem.c drivers/bus/sunxi_nsi.c drivers/soc/sunxi/sunxi_sram.c drivers/soc/sunxi/sunxi-dump.c drivers/net/phy/sunxi-ephy.c arch/arm/mach-sunxi/platsmp.c; do
 bash $R/29_prep.sh $f
 for b in gk d1; do [ -f ~/tools/bsp/$b/$f ] && echo "$b: $(wc -l < ~/tools/bsp/$b/$f) lines ~/tools/bsp/$b/$f"; done
done
