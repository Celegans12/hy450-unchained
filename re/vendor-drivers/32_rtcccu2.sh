#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
G=~/tools/bsp/gk/drivers/clk/sunxi-ng
ls $G | grep -i rtc
grep -n "set_reg" $G/ccu_common.h
f=$(ls $G/ccu-sun*-rtc.c 2>/dev/null | head -1); echo "== template: $f"; sed -n 1,200p $f
{ echo "set width 0"
  for l in 0 2 7 13 15 4 10; do echo "print *(char **)&'ccu-sun50iw12-rtc.c'::__compound_literal.$l"; done
  echo "print *'ccu-sun50iw12-rtc.c'::sun50iw12_rtc_ccu_hw_clks.hws@10"
} > /tmp/rtc2.gdb
gdb -q -batch -nx -x /tmp/rtc2.gdb $V 2>&1 | cut -c1-400
