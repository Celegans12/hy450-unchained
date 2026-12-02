#!/bin/bash
F=~/tools/bsp/uboot-h713/arch/arm/mach-sunxi/dram_sun50iw12.c
sed -n 300,365p $F
echo "......"
sed -n 770,872p $F
