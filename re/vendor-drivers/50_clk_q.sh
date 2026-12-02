#!/bin/bash
# quick symbol/string lookups in the stock vmlinux. usage: 50_clk_q.sh nm 'regex' | str ADDR | gdb 'cmd'
. <project>/mods/kernel/env.sh
V=~/ota-work/apctv/vmx/vmlinux
case $1 in
nm) ${CROSS_COMPILE}nm -S $V | grep -E "$2" ;;
str) shift; for a in "$@"; do python3 -I <project>/re/vendor-drivers/27_strs.py $a; done ;;
gdb) shift; gdb -q -batch -nx -ex "set width 0" "${@/#/-ex=}" $V 2>&1 ;;
esac
