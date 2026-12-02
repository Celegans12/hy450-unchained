#!/bin/bash
# Which source file/line defines each symbol (DWARF): 43_sens_where.sh sym1 sym2 ...
V=~/ota-work/apctv/vmx/vmlinux
args=(-ex "set width 0")
for s in "$@"; do args+=(-ex "echo \\n== $s: " -ex "info line $s" -ex "info address $s"); done
gdb -q -batch -nx "${args[@]}" $V 2>&1
