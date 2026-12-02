#!/bin/bash
# Inspect build kit for the CCU/pinctrl reconstruction work.
. <project>/mods/kernel/env.sh
grep -E "CONFIG_DEBUG_INFO|CONFIG_CC_OPTIMIZE|CONFIG_MODVERSIONS|CONFIG_PM_SLEEP=|CONFIG_PINCTRL_SUN50IW12|CONFIG_SUN50IW12_CCU" $KDIR/.config
ls $KB/build/ | head -30
ls $KDIR/drivers/clk/sunxi-ng $KDIR/drivers/pinctrl/sunxi 2>&1 | head
ls ~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel | head -50
