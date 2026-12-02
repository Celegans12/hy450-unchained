#!/bin/bash
# Run a gdb command file against the stock vmlinux: 51_aud_gdb.sh <cmds.gdb>
V=~/ota-work/apctv/vmx/vmlinux
gdb -q -batch -nx -ex "set width 0" -ex "set print pretty on" -x "$1" $V 2>&1 | grep -v "^warning"
