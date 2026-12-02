#!/bin/bash
# usage: 52_inp_gdb.sh 'gdb cmd' ['gdb cmd' ...]
V=~/ota-work/apctv/vmx/vmlinux
args=()
for c in "$@"; do args+=(-ex "$c"); done
GDB=$(command -v gdb-multiarch || command -v gdb)
$GDB -q -batch -nx "${args[@]}" $V 2>&1 | grep -v '^warning'
