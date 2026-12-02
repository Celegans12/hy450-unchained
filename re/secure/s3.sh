#!/bin/bash
O=<project>/re/secure
V=~/ota-work/apctv/vmx/vmlinux
cd $O
arm-linux-gnueabi-objdump -d --start-address=0xc0598af8 --stop-address=0xc0598fe0 $V > kern_sunxi_smc.dis
grep -E "mov.*#|movw|movt|cmp|ldr.*pc|bl\s" kern_sunxi_smc.dis | head -120
