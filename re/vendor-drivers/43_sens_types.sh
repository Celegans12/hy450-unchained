#!/bin/bash
# Print struct layouts from the stock vmlinux: 43_sens_types.sh "struct a" "struct b" ...
V=~/ota-work/apctv/vmx/vmlinux
args=(-ex "set width 0" -ex "set print type hex on")
for t in "$@"; do args+=(-ex "echo \\n==== $t\\n" -ex "ptype /o $t"); done
gdb -q -batch -nx "${args[@]}" $V 2>&1 | grep -v "^/\* XXX"
