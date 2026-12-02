#!/bin/bash
# Sparse shallow clone of the mainline H713 U-Boot fork: DRAM code, configs, device trees. Read-only reference.
set -e
mkdir -p ~/tools/bsp && cd ~/tools/bsp
if [ ! -d uboot-h713/.git ]; then
  git clone -q --depth 1 --filter=blob:none --sparse -b h713-hy310 https://github.com/well0nez/u-boot.git uboot-h713
fi
cd uboot-h713
git sparse-checkout set arch/arm/mach-sunxi configs arch/arm/dts arch/arm/include/asm/arch-sunxi board/sunxi
git log -1 --format='%h %cd %s'
ls arch/arm/mach-sunxi | grep -iE "dram|h713|iw12"
ls configs | grep -iE "hy|h713|l018"
