#!/bin/bash
set -o pipefail
cd ~/build/h713
O=/work/mainline/build/uboot-hy450-test
podman exec -w /work h713-build bash -c "mainline/build/uboot-build.sh $O hy450 hy450test" > mainline/build/log-uboot-test.txt 2>&1; echo "rc=$?"
C=mainline/build/uboot-hy450-test/.config
grep -E "^CONFIG_(DRAM_CLK|DRAM_SUNXI_PARA1|DRAM_SUNXI_PARA2|DRAM_SUNXI_TPR11|DRAM_SUNXI_TPR13|ENV_IS_NOWHERE|ENV_IS_IN_MMC|CMD_SAVEENV|H713_POWER_GATE|USB_GADGET|USB_EHCI_HCD|IDENT_STRING|DEFAULT_DEVICE_TREE|H713_MIPS_BOOT)=" $C
grep -E "^# CONFIG_(ENV_IS_IN_MMC|CMD_SAVEENV|H713_POWER_GATE|USB_GADGET) " $C
ls -la mainline/build/uboot-hy450-test/u-boot-sunxi-with-spl.bin mainline/build/uboot-hy450-test/spl/sunxi-spl.bin 2>&1
strings mainline/build/uboot-hy450-test/u-boot-sunxi-with-spl.bin | grep -m2 -E "U-Boot 20|HY450"
