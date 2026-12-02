#!/bin/bash
# Which compile units (and which header files in the line tables) do not exist in vanilla 5.4.99?
O=<project>/re/vendor-drivers/out
. <project>/mods/kernel/env.sh >/dev/null 2>&1
VAN=${KDIR:-~/kbuild/linux-5.4.99}; [ -d "$VAN" ] || VAN=$(ls -d ~/kbuild/linux-5.4* | head -1)
echo "vanilla: $VAN"
P='/home/hotack/hotack_workspace/Allwiner/H713_SDK_V1.3_NEW/longan/kernel/linux-5.4/'
sed "s#^$P##" $O/cu_all.txt | sort -u > $O/cu_rel.txt
: > $O/cu_added.txt
while read f; do case "$f" in /*|"<"*) echo "$f" >> $O/cu_other.txt; continue;; esac
  [ -e "$VAN/$f" ] || echo "$f" >> $O/cu_added.txt; done < $O/cu_rel.txt
wc -l $O/cu_rel.txt $O/cu_added.txt
grep -vE "^(drivers/(clk|mmc|usb|pinctrl)/)" $O/cu_added.txt
echo "== CUs outside the kernel tree"; sort -u $O/cu_other.txt 2>/dev/null | head -20
