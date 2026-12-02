#!/bin/bash
A=~/ota-work/fanmod/vb/x/lib/modules/sunxi_addr.ko
echo "== rodata.str1.1"; arm-linux-gnueabi-objdump -s -j .rodata.str1.1 $A
echo "== data"; arm-linux-gnueabi-objdump -s -j .data $A | head -20
echo "== probe full"; arm-linux-gnueabi-objdump -dr --no-show-raw-insn $A | awk '/<addr_mgt_probe>:/,/^$/' | sed -n 60,140p
echo "== env entries (values redacted)"
strings -n 4 <project>/backup/partitions/env_a.img | grep -E "^(wifi_mac|bt_mac|mac_addr|snum|specialstr)=|mac|setargs" | sed -E 's/(=)([0-9A-Fa-f]{2}:){3}[0-9A-Fa-f:]+/\1XX:XX:XX:REDACTED/g' | head -20
