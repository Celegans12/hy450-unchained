#!/bin/bash
# Add the HY450 to the working clone ~/build/h713: board dir, kernel patch (new DTS + Makefile line, last in the
# series), U-Boot defconfig in the u-boot submodule. Only our working clone is changed.
set -e
B=~/build/h713
M=<project>/mods/mainline-hy450
P=$B/mainline/patches/kernel/0900-arm64-dts-h713-add-the-hy450-board-dts.patch
mkdir -p $B/boards/hy450
cp $M/boards/hy450/* $B/boards/hy450/
DTS=$M/arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts
N=$(wc -l < $DTS)
{
cat <<'EOF'
From: HY450 owner's local build
Subject: arm64: dts: h713: add the HY450 board dts

The MagCubic HY450: electrically the HY310 (the same display.bin byte for byte, the same panel raster and DRAM
PHY words, the same pins) with 2 GiB of DDR3 and a Sensortek accelerometer at 0x18 that reads ID 0x87 - the
HY320's STK8BA58. Profile only: written offline from the board's stock tree and eMMC backup (2026-12-02).
---
diff -ruN a/arch/arm64/boot/dts/allwinner/Makefile b/arch/arm64/boot/dts/allwinner/Makefile
--- a/arch/arm64/boot/dts/allwinner/Makefile
+++ b/arch/arm64/boot/dts/allwinner/Makefile
@@ -65,6 +65,7 @@
 dtb-$(CONFIG_ARCH_SUNXI) += sun50i-h713-hy320.dtb
 dtb-$(CONFIG_ARCH_SUNXI) += sun50i-h713-hy300-t08.dtb
 dtb-$(CONFIG_ARCH_SUNXI) += sun50i-h713-hy300-2023.dtb
 dtb-$(CONFIG_ARCH_SUNXI) += sun50i-h713-hy300-2023-fw202312.dtb
+dtb-$(CONFIG_ARCH_SUNXI) += sun50i-h713-hy450.dtb
 dtb-$(CONFIG_ARCH_SUNXI) += sun55i-a527-cubie-a5e.dtb
 dtb-$(CONFIG_ARCH_SUNXI) += sun55i-h728-x96qpro+.dtb
EOF
echo "diff -ruN a/arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts b/arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts"
echo "--- /dev/null"
echo "+++ b/arch/arm64/boot/dts/allwinner/sun50i-h713-hy450.dts"
echo "@@ -0,0 +1,$N @@"
sed 's/^/+/' $DTS
} > $P
grep -q '^0900-arm64-dts-h713-add-the-hy450-board-dts.patch$' $B/mainline/patches/kernel/series || \
  echo '0900-arm64-dts-h713-add-the-hy450-board-dts.patch' >> $B/mainline/patches/kernel/series
cp $M/u-boot/configs/hy450_defconfig $B/mainline/external/u-boot/configs/
tail -2 $B/mainline/patches/kernel/series; ls $B/boards/hy450; ls -la $B/mainline/external/u-boot/configs/hy450_defconfig
cd $B && bash boards/check.sh 2>&1 | tail -8
