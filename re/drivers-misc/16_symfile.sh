#!/bin/bash
# Map every vmlinux symbol to its source file (addr2line), keep vendor-ish files
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/drivers-misc
arm-linux-gnueabi-nm $V | awk '$2 ~ /[tTdDbBrR]/ {print $1, $2, $3}' > /tmp/syms.txt
awk '{print "0x"$1}' /tmp/syms.txt | arm-linux-gnueabi-addr2line -e $V > /tmp/a2l.txt
paste -d' ' /tmp/syms.txt /tmp/a2l.txt | sed 's#/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/##' > /tmp/symfile.txt
grep -E " (drivers/(char/(sunxi|dump_reg)|misc/|soc/sunxi|media/rc/(sunxi|rc-sunxi)|input/(keyboard/sunxi|sensor/sunxi_gpadc|sensor/gsensor)|nvmem/sunxi|rtc/rtc-sunxi|bus/sunxi|rpmsg/sunxi|power/supply/virtual|regulator/sunxi|thermal/sunxi|cpufreq/sun50i|watchdog/sunxi|hwspinlock/sunxi|iommu/sunxi|pwm/pwm-sunxi|gpio/gpio-sunxi|sunxi_drm_heap|irqchip/irq-sunxi))" /tmp/symfile.txt | sort -k4 > $O/16_vendor_symfile.txt
wc -l $O/16_vendor_symfile.txt
