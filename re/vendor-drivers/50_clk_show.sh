#!/bin/bash
# usage: 50_clk_show.sh <dumpfile> sym1 sym2 ...  -> print the dump block of each symbol, skipping zero/NULL runtime fields
D=$1; shift
for s in "$@"; do
  awk -v s="$s" '/^## /{on=($2==s)} on' $D | grep -vE "\.(base|lock|core|clk) = (NULL|0)$|= NULL$| = 0$"
done
