#!/bin/bash
# Official compile/CRC check of the four reconstructions + function size comparison vs stock.
R=<project>/re/vendor-drivers
G=~/tools/bsp/gk
for x in "ccu ccu drivers/clk/sunxi-ng/ccu-sun50iw12.c" "rccu ccu drivers/clk/sunxi-ng/ccu-sun50iw12-r.c" \
         "pio pin drivers/pinctrl/sunxi/pinctrl-sun50iw12.c" "rpio pin drivers/pinctrl/sunxi/pinctrl-sun50iw12-r.c"; do
  set -- $x; echo "===== $3"
  EXTRA_CFLAGS=-I$G/$(dirname $3) bash $R/30_buildtest.sh clk$1 $3
done
. <project>/mods/kernel/env.sh
echo "===== function sizes (stock vmlinux vs our -g objects; ours include mcount/no LTO differences)"
for f in of_sun50iw12_ccu_init of_sun50iw12_r_ccu_init sun50iw12_pinctrl_probe sun50iw12p1_pinctrl_suspend_noirq sun50iw12p1_pinctrl_resume_noirq sun50iw12_r_pinctrl_probe; do
  s=$(${CROSS_COMPILE}nm -S ~/ota-work/apctv/vmx/vmlinux | awk -v f=$f '$4==f{print $2}')
  o=$(${CROSS_COMPILE}nm -S $KB/build/src-rec/*_rec.o 2>/dev/null | awk -v f=$f '$4==f{print $2}')
  echo "$f stock=$s ours=$o"
done
