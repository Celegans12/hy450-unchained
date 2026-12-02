#!/bin/bash
# Dump functions / variables / types with file:line from the DWARF vmlinux (gdb reads ARM DWARF fine for static queries).
O=<project>/re/vendor-drivers/out/gdb; mkdir -p $O
V=~/ota-work/apctv/vmx/vmlinux
time gdb -q -batch -nx \
  -ex "set pagination off" -ex "set width 0" -ex "set print type hex on" \
  -ex "set logging file $O/functions.txt" -ex "set logging redirect on" -ex "set logging overwrite on" -ex "set logging on" \
  -ex "info functions" -ex "set logging off" \
  -ex "set logging file $O/variables.txt" -ex "set logging on" -ex "info variables" -ex "set logging off" \
  -ex "set logging file $O/types.txt" -ex "set logging on" -ex "info types" -ex "set logging off" \
  $V > $O/gdb.log 2>&1
ls -la $O; tail -3 $O/gdb.log
