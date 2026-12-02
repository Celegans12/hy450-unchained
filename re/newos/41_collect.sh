#!/bin/bash
# Collect the HY450 test boot files into the project folder, with checksums and build facts.
B=~/build/h713/mainline/build
O=<project>/mods/mainline-hy450/out
mkdir -p $O
cp $B/out/bl31.bin $B/out/h713-kernel.fit $B/out/h713-kernel.its $B/out/Image.gz $B/out/sun50i-h713-hy450.dtb $B/out/sunxi-fel $O/
cp $B/uboot-hy450-test/u-boot-sunxi-with-spl.bin $O/u-boot-sunxi-with-spl-hy450test.bin
cp $B/uboot-hy450-test/spl/sunxi-spl.bin $O/sunxi-spl-hy450test.bin
cp $B/uboot-hy450-test/u-boot.bin $O/u-boot-hy450test.bin 2>/dev/null
cp $B/uboot-hy450-test/.config $O/uboot-hy450test.config
cd $O && sha256sum * > SHA256SUMS
{
echo "HY450 test boot files, built $(date -Iseconds) in the h713-build container (Ubuntu 24.04, clang $(podman exec h713-build clang --version | head -1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'))"
echo "project: $(cd ~/build/h713 && git log -1 --format='%h %cd') + local HY450 board (boards/hy450, kernel patch 0900, hy450_defconfig, fragment h713_hy450test)"
echo "submodules:"; (cd ~/build/h713 && git submodule status | grep -v crust)
echo "kernel: Linux 6.18.38 + 376 series patches; tree $(ls -d $B/linux-6.18.38-* | xargs basename); 51 modules in $B/modroot.*"
echo "U-Boot: hy450 base + role hy450test (= host + ENV_IS_NOWHERE, no saveenv, no power gate)"
echo "NOTHING HERE HAS RUN ON HARDWARE. Do not write any of it to the eMMC."
} > BUILD.txt
cat BUILD.txt; ls -la
