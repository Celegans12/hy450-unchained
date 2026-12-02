#!/bin/bash
# Is the HY450's display firmware a revision the mainline U-Boot knows? Plus its panel config.
F=~/ota-work/tree/july/vendor/etc/display/mips/display.bin
echo "== our display.bin"; stat -c %s $F; sha256sum $F | cut -c1-64; strings -n 6 $F | grep -iE "ADT|20[12][0-9]|version|ver[ :]" | head -5
U=~/tools/bsp/uboot-h713/arch/arm/mach-sunxi/h713_mips.c
echo "== U-Boot firmware revision rows"; grep -n -iE "fw_revs|sha|size|\"ADT|revision|name" $U | head -40
echo "== panel_config.ini"; P=~/ota-work/tree/july/vendor/etc/tvconfig/panel_config/panel_config.ini
grep -v "^\s*[;#]" $P | grep -v "^\s*$" | head -60
echo "== Reserve0 copy?"; strings -n 8 <project>/backup-20261202/Reserve0_a.img | grep -iE "ProjectID|HTotal|VTotal|pwm_channel" | head
