#!/bin/bash
# Import the stock U-Boot (July) as raw Thumb/ARM at 0x4a000000, analyse, decompile the USB-stick update routines.
export GHIDRA_HEADLESS_MAXMEM=6G; export JAVA_HOME=$HOME/tools/jdkroot/usr/lib/jvm/java-25-openjdk-amd64
G=~/tools/ghidra_new/ghidra_12.2_PUBLIC
B=<project>/re/bootloader
cp $B/work/items/boot_package_u-boot.bin ~/tools/ghproj/uboot-july.bin
$G/support/analyzeHeadless ~/tools/ghproj uboot -import ~/tools/ghproj/uboot-july.bin -overwrite \
  -loader BinaryLoader -loader-baseAddr 0x4a000000 -processor ARM:LE:32:v7 -noanalysis \
  -scriptPath <project>/re/vendor-drivers/ghidra \
  -postScript DecompileAt.java $B/out_uboot_autoupdate2.c 1 0x4a054118 0x4a0541bc 0x4a0582c4 0x4a002bc4 0x4a016d60 \
  > ~/tools/ghproj/uboot.log 2>&1
grep -E "REPORT|DecompileAt|ERROR" ~/tools/ghproj/uboot.log | tail -5
wc -l $B/out_uboot_autoupdate2.c
