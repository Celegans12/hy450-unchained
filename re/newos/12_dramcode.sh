#!/bin/bash
# How does the mainline H713 U-Boot SPL use para1/para2 (size, ranks, geometry)? Search the U-Boot patch mirror.
R=~/fwdl/repos/allwinner-h713-linux
cd $R/uboot-h713 2>/dev/null || { echo "no uboot-h713"; exit; }
ls | head -5; ls | wc -l
grep -l "dram_sun50iw12" *.patch | head -5
grep -h -n -E "para1|para2|dram_size|get_ram_size|auto.?scan|rank|row_bits|SZ_2G|0x80000000|clrsetbits.*0x1000" $(grep -l "dram_sun50iw12" *.patch) | head -60
echo "== docs about 2 GiB / LPDDR3 / size"
grep -rn -iE "2 ?GiB|2048 MiB|para2|dram size" $R/docs/hardware.md $R/docs/uboot/*.md 2>/dev/null | head -20
