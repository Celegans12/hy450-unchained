#!/bin/bash
# prep all 5 input-related vendor driver files
D=<project>/re/vendor-drivers
for p in drivers/input/keyboard/sunxi-keyboard.c drivers/media/rc/sunxi-ir-dev.c drivers/media/rc/rc-sunxi-keymaps.c drivers/irqchip/irq-sunxi-nmi.c drivers/char/sunxi-sysinfo/sunxi-smc.c; do
  echo "=== $p"
  bash $D/29_prep.sh $p 2>&1 | tail -5
done
for p in drivers/input/keyboard/sunxi-keyboard.c drivers/media/rc/sunxi-ir-dev.c drivers/media/rc/rc-sunxi-keymaps.c drivers/irqchip/irq-sunxi-nmi.c drivers/char/sunxi-sysinfo/sunxi-smc.c; do
  for b in ~/tools/bsp/gk ~/tools/bsp/d1; do ls -la $b/$p 2>&1; done
  ls $b/$(dirname $p) | head -50 >/dev/null
done
ls ~/tools/bsp/gk/drivers/char/sunxi-sysinfo/ ~/tools/bsp/gk/drivers/media/rc/ | grep -i sunxi
