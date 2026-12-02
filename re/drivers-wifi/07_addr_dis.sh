#!/bin/bash
A=~/ota-work/fanmod/vb/x/lib/modules/sunxi_addr.ko
arm-linux-gnueabi-objdump -dr --no-show-raw-insn $A | awk '/<addr_factory>:/,/^$/' | head -150
echo "===== probe"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $A | awk '/<addr_mgt_probe>:/,/^$/' | grep -E "bl|R_ARM|ldr" | head -60
echo "===== rodata"; arm-linux-gnueabi-objdump -s -j .rodata.str1.4 $A | head -60
echo "===== env/bootloader mac keys (names only)"
P=<project>/backup/partitions
for f in env_a.img bootloader_a.img private.img; do echo "-- $f"; strings -n 4 $P/$f | grep -ioE "(wifi_mac|bt_mac|mac_addr|addr_wifi|addr_bt|addr_mgt|specialstr|snum|mac=)[a-z_]*" | sort | uniq -c | head; done
