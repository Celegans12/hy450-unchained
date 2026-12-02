#!/bin/bash
# gdb print expressions against the stock vmlinux: 43_sens_gdbp.sh 'expr1' 'expr2' ...
V=~/ota-work/apctv/vmx/vmlinux
args=(-ex "set width 0" -ex "set print pretty on")
for e in "$@"; do args+=(-ex "echo \\n== $e\\n" -ex "print $e"); done
gdb -q -batch -nx "${args[@]}" $V 2>&1
