#!/bin/bash
# OWA + TWI leftovers: mixer control, set_sysclk disasm, clk_init line numbers, kit header check.
V=~/ota-work/apctv/vmx/vmlinux
. <project>/mods/kernel/env.sh >/dev/null 2>&1
OD=${CROSS_COMPILE}objdump
gdb -q -batch -nx -ex 'print *(struct soc_mixer_control *)0xc149cbb4' -ex 'print owa_rx_data_type_enum' -ex 'print owa_hub_mode_enum' -ex 'print sunxi_owa_dai.capture.rates' $V 2>&1
echo "=== set_sysclk"
$OD -d --start-address=0xc0841180 --stop-address=0xc0841308 $V | tail -n +7 | grep -vE "^\s*$"
echo "=== clk_init movw"
$OD -d --start-address=0xc06f3f98 --stop-address=0xc06f4104 $V | grep -E "movw|mov\s+r[0-9], #[0-9]{3,}|bl\s" | head -40
echo "=== kit headers"
ls $KDIR/include/linux/ | grep -iE "sunxi|aw_" | head; ls $KDIR/sound/soc/sunxi 2>/dev/null | head; find $KDIR -name "sunxi-pcm.h" -o -name "sunxi-spdif.h" -o -name "sunxi-owa.h" -o -name "sunxi-gpio.h" 2>/dev/null | head
grep -n "SUNXI_AUDIO_CMA\|struct sunxi_dma_params\|asoc_dma_platform_register" -A8 ~/tools/bsp/gk/sound/soc/sunxi/sunxi-pcm.h | head -40
grep -n "define" ~/tools/bsp/gk/sound/soc/sunxi/sunxi-spdif.h | head -150
grep -n "struct gpio_config" -A8 ~/tools/bsp/gk/include/linux/sunxi-gpio.h
