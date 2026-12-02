#!/bin/bash
# Resolve __func__.NNNNN strings of twi-sunxi.c and sunxi-owa.c
R=<project>/re/vendor-drivers
V=~/ota-work/apctv/vmx/vmlinux
nm -n $V > /tmp/nm_all.txt
for range in "c0ebdf00 c0ebe800" "c0ee8000 c0ee8800"; do
  set -- $range
  awk -v a=$1 -v b=$2 '$1>=a && $1<=b' /tmp/nm_all.txt | while read addr t name; do
    case $name in __func__*|__warned*|__key*) echo "$addr $name $(python3 -I $R/27_strs.py $addr | cut -d' ' -f2-)";; *) echo "$addr $name";; esac
  done
done
echo "=== __param / debug"
grep -E "__param_debug|__param_str_debug|debug_mask$" /tmp/nm_all.txt | head
awk '$1>="c147d300" && $1<="c147d400"' /tmp/nm_all.txt
