#!/bin/bash
# RTC CCU: hw.init of each clock, onecell hws[], compatibles, and the set_reg helpers.
V=~/ota-work/apctv/vmx/vmlinux
. <project>/mods/kernel/env.sh >/dev/null 2>&1
{
echo "set width 0"; echo "set print pretty off"; echo "set print symbol on"
for c in iosc_clk ext32k_gate_clk dcxo24M_div32k_clk rtc_spi_clk dcxo24M_wakeup_clk; do
  echo "echo \\n== $c\\n"; echo "print *'ccu-sun50iw12-rtc.c'::$c.common.hw.init"; echo "print/x 'ccu-sun50iw12-rtc.c'::$c.common.reg"; echo "print/x 'ccu-sun50iw12-rtc.c'::$c.common.features"; done
for c in osc32k_clk rtc32k_clk rtc_32k_fanout_clk; do
  echo "echo \\n== $c\\n"; echo "print *'ccu-sun50iw12-rtc.c'::$c.common.hw.init"; echo "print/x 'ccu-sun50iw12-rtc.c'::$c.common.reg"; echo "print/x 'ccu-sun50iw12-rtc.c'::$c.enable"; done
for c in iosc_div32k_clk rtc_1k_clk; do echo "echo \\n== $c\\n"; echo "print *'ccu-sun50iw12-rtc.c'::$c.hw.init"; done
echo "echo \\n== hws\\n"; echo "print 'ccu-sun50iw12-rtc.c'::sun50iw12_rtc_ccu_hw_clks"
echo "echo \\n== ids\\n"; echo "print 'ccu-sun50iw12-rtc.c'::sun50iw12_rtc_ccu_ids[0].compatible"; echo "print 'ccu-sun50iw12-rtc.c'::sun50iw12_rtc_ccu_ids[1].compatible"
echo "echo \\n== desc\\n"; echo "print 'ccu-sun50iw12-rtc.c'::sun50iw12_rtc_ccu_desc"
echo "info line set_reg"; echo "info line set_reg_key"; echo "info scope set_reg"
} > /tmp/rtc.gdb
gdb -q -batch -nx -x /tmp/rtc.gdb $V 2>&1 | grep -vE "^\s*$" | sed -E 's/android_kabi_reserved[0-9] = 0, //g' | cut -c1-300
${CROSS_COMPILE}nm $V | grep -E " set_reg"
for m in description author license version; do :; done
python3 -I <project>/re/vendor-drivers/27_strs.py c12055af c120556c c120554b c120552b
