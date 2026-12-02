#!/bin/bash
F=~/tools/bsp/uboot-h713/arch/arm/mach-sunxi/dram_sun50iw12.c
wc -l $F
grep -n -iE "para1|para2|size|rank|row|bank|get_ram|auto|2048|SZ_|dual|col" $F | head -80
