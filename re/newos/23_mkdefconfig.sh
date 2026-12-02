#!/bin/bash
# hy450_defconfig = hy310_defconfig with the HY450's boot0 words (para1/para2/tpr0..2) and its ident string.
S=~/tools/bsp/uboot-h713/configs/hy310_defconfig
O=<project>/mods/mainline-hy450/u-boot/configs/hy450_defconfig
mkdir -p $(dirname $O)
{
echo "# MagCubic HY450 -- board base, derived from hy310_defconfig (2026-12-02, offline; nothing has run)."
echo "# Same display firmware, panel raster and DRAM PHY words as the HY310; 2 GiB: para1 0x1104 / para2"
echo "# 0x08000000 from both boot0 copies of the owner's eMMC (boards/hy450/uboot.config explains each word)."
sed -e '1,/^CONFIG_ARM=y/{/^CONFIG_ARM=y/!d}' \
    -e 's/^CONFIG_DRAM_SUNXI_PARA1=.*/CONFIG_DRAM_SUNXI_PARA1=0x00001104/' \
    -e 's/^CONFIG_DRAM_SUNXI_PARA2=.*/CONFIG_DRAM_SUNXI_PARA2=0x08000000/' \
    -e 's/^CONFIG_DRAM_SUNXI_TPR0=.*/CONFIG_DRAM_SUNXI_TPR0=0x004a2195/' \
    -e 's/^CONFIG_DRAM_SUNXI_TPR1=.*/CONFIG_DRAM_SUNXI_TPR1=0x02423190/' \
    -e 's/^CONFIG_DRAM_SUNXI_TPR2=.*/CONFIG_DRAM_SUNXI_TPR2=0x0008b061/' $S
echo 'CONFIG_IDENT_STRING=" HY450"'
} > $O
diff <(grep -v '^#' $S) <(grep -v '^#' $O)
echo "written $O"
