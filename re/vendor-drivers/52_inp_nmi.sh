#!/bin/bash
D=<project>/re/vendor-drivers
cat $D/52_inp_nmi_hdr.txt ~/tools/bsp/gk/drivers/irqchip/irq-sunxi-nmi.c > $D/src-reconstructed/drivers/irqchip/irq-sunxi-nmi.c
rm -f $D/52_inp_nmi_hdr.txt
bash $D/30_buildtest.sh nmi drivers/irqchip/irq-sunxi-nmi.c
