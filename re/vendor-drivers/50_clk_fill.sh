#!/bin/bash
# usage: 50_clk_fill.sh target.c table.txt   -> replace the @@PINS@@ line with the generated pin table
sed -i -e "/@@PINS@@/{r $2" -e 'd}' "$1"
grep -c SUNXI_PIN\( "$1"
