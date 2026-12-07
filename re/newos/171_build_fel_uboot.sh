#!/bin/bash
# Build the HY450 local U-Boot roles and check the merged .config kept what matters:
#   hy450fel  -> mainline/build/uboot-hy450-fel  (FEL debug: gadget + fastboot + console record, 172)
#   hy450test -> mainline/build/uboot-hy450-test (FEL test boots: 165 stick, 170 RAM test)
# Both: no eMMC environment, no saveenv, BOOTDELAY=-2 (no key check: a floating UART RX can stop autoboot).
set -o pipefail
cd ~/build/h713
podman start h713-build >/dev/null
for r in hy450fel hy450test; do
  cp <project>/mods/mainline-hy450/u-boot/configs/fragments/h713_$r.config \
     mainline/external/u-boot/configs/fragments/h713_$r.config
  O=mainline/build/uboot-hy450-${r#hy450}
  podman exec -w /work h713-build bash -c "mainline/build/uboot-build.sh /work/$O hy450 $r" > mainline/build/log-uboot-$r.txt 2>&1
  echo "== $r rc=$?"; tail -1 mainline/build/log-uboot-$r.txt
  C=$O/.config
  grep -E "^CONFIG_(BOOTCOMMAND|EFI_VARIABLE_FILE_STORE|EFI_VARIABLE_NO_STORE|BOOTDELAY|FASTBOOT_BUF_ADDR|USB_GADGET_VENDOR_NUM|USB_GADGET_PRODUCT_NUM|DRAM_CLK)=" $C | tr '\n' ' '; echo
  want="ENV_IS_NOWHERE CMD_GPIO"
  [ $r = hy450fel ] && want="$want USB_GADGET USB_MUSB_GADGET USB_FUNCTION_FASTBOOT FASTBOOT_OEM_RUN CONSOLE_RECORD FASTBOOT_CMD_OEM_CONSOLE"
  for s in $want; do grep -q "^CONFIG_$s=y" $C && echo -n "$s:y " || echo -n "$s:MISSING "; done; echo
  for s in ENV_IS_IN_MMC ENV_IS_IN_FAT FASTBOOT_FLASH CMD_SAVEENV H713_POWER_GATE; do
    grep -q "^CONFIG_$s=y" $C && echo -n "$s:ON(bad) " || echo -n "$s:off "
  done; echo
  ls -la $O/u-boot-sunxi-with-spl.bin
done
