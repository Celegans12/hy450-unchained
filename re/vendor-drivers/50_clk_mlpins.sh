#!/bin/bash
# Compare vendor pin tables with the mainline H713 project's pinctrl patches (0002 pio, 0003 r-pio).
R=<project>/re/vendor-drivers; O=$R/out/clkcmp
P=~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel
W=~/kbuild/clkwork; mkdir -p $W
sed -n 's/^+//p' $P/0002-*.patch > $W/ml_pio.c
sed -n 's/^+//p' $P/0003-*.patch > $W/ml_rpio.c
grep -c "SUNXI_PIN(" $W/ml_pio.c $W/ml_rpio.c
python3 -I $R/50_clk_pins.py $O/pinctrl-sun50iw12.vendor.txt $W/ml_pio.c sun50iw12_pins $W/ml_pins.txt $O/pins.vs_mainline.sum
python3 -I $R/50_clk_pins.py $O/pinctrl-sun50iw12-r.vendor.txt $W/ml_rpio.c sun50iw12_r_pins $W/ml_rpins.txt $O/rpins.vs_mainline.sum
grep -nE "irq_bank|pin_base|io_bias|hw_type|power_source|BANK_OFFSET|irq_banks" $W/ml_pio.c $W/ml_rpio.c
