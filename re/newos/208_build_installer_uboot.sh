#!/bin/bash
# Build upstream's "installer" U-Boot role for the HY450 board (build 2e install tool, 2026-12-11):
#   mainline/build/uboot-hy450-installer/u-boot-sunxi-with-spl.bin
# The role (external/u-boot/configs/fragments/h713_installer.config): started over FEL, no environment
# (ENV_IS_NOWHERE), no boot: bootcmd = "usb start; ums 0 mmc <n>" exposes the eMMC to the PC as a USB drive,
# which re/newos/210_emmc_install.sh then checks and writes. This script only builds; nothing touches a device.
# Checks: the merged .config keeps the role, ums/gadget are in, and which U-Boot mmc number is the eMMC
# (soc/4022000.mmc = MMC2): the role's "ums 0 mmc 1" was written for the HY310 base.
set -o pipefail
cd ~/build/h713
podman start h713-build >/dev/null
O=mainline/build/uboot-hy450-installer
rm -rf $O
podman exec -w /work h713-build bash -c "mainline/build/uboot-build.sh /work/$O hy450 installer" > mainline/build/log-uboot-installer.txt 2>&1
echo "== installer rc=$?"; tail -2 mainline/build/log-uboot-installer.txt
C=$O/.config
grep -E "^CONFIG_(BOOTCOMMAND|PREBOOT|BOOTDELAY|DEFAULT_DEVICE_TREE|MMC_SUNXI_SLOT_EXTRA|USB_GADGET_VENDOR_NUM|USB_GADGET_PRODUCT_NUM)=" $C
for s in ENV_IS_NOWHERE CMD_USB_MASS_STORAGE USB_GADGET USB_MUSB_GADGET USB_FUNCTION_MASS_STORAGE MMC_SUNXI; do
  grep -q "^CONFIG_$s=y" $C && echo -n "$s:y " || echo -n "$s:MISSING "; done; echo
for s in ENV_IS_IN_MMC CMD_SAVEENV H713_POWER_GATE; do
  grep -q "^CONFIG_$s=y" $C && echo -n "$s:ON(bad) " || echo -n "$s:off "; done; echo
# mmc numbering: U-Boot numbers mmc devices by the DT's mmcN aliases (else probe order)
D=$O/u-boot.dtb
[ -f $D ] && { echo "== DT aliases"; fdtget -p $D /aliases 2>/dev/null | while read -r a; do echo "  $a = $(fdtget $D /aliases $a)"; done; }
ls -la $O/u-boot-sunxi-with-spl.bin && sha256sum $O/u-boot-sunxi-with-spl.bin
