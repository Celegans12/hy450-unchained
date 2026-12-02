#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/vendor-drivers/out
echo "== statics near report_cnt / jmp_cnt"
nm -n $V | awk '{a=strtonum("0x"$1)} (a>=0xc147b700 && a<0xc147b740) || (a>=0xc1545c68 && a<0xc1545c84) {print}'
echo "== tanvlist (89 ints)"
gdb -q -batch -nx -ex "set width 0" -ex "print tanvlist" $V 2>&1 | cut -c1-900
gdb -q -batch -nx -ex "set width 0" -ex "ptype tanvlist" -ex "print sizeof(tanvlist)" $V 2>&1 | tail -2
echo "== callers of vendor functions in the stk decompile"
awk '/^\/\/ ---- line/{fn=$5} /shake_for_vafocus\(|stk_get_tandu\(|sc7a20_reg_init\(|angle_offset_nb|work_stk_angle_offset_run|angle_offset_workqueue|stk_data_tmp|get_sensor_(dir|swipe|pianzhou)/{print fn}' $O/prep/stk83xx_qualcomm/compact.c $O/prep/stk83xx/compact.c | sort | uniq -c
echo "== device_chip / sc7a20 strings"
strings -n 6 $V | grep -iE "sc7a20|cjs[0-9]|stk_wrapper|device_chip" | sort -u | head -20
