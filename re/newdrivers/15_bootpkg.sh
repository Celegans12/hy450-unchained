#!/bin/bash
# boot_package versions: U-Boot, BL31/ATF, OP-TEE, SCP/arisc, plus sunxi_version.
OURS=$(find ~/ota-work/current-bootloader ~/ota-work -maxdepth 3 -iname 'boot_package*' 2>/dev/null | head -1); echo "ours pkg: $OURS"
for p in $OURS ~/fwdl/hy300pro_h713_apctv/drv/img/boot_package.fex ~/fwdl/hy350max_20260113/drv/img/boot_package.fex ~/fwdl/hy450max_mf/drv/img/boot_package.fex; do
  echo "== ${p#$HOME/} $(sha256sum $p | cut -c1-12)"
  # sunxi package item names
  strings -n 4 $p | grep -E '^(u-boot|monitor|scp|optee|dtb|soc-cfg|logo|shutdowncharge|androidcharge|boot_logo)$' | tr '\n' ' '; echo
  strings -n 6 $p | grep -E 'U-Boot 20[0-9]{2}|OP-TEE version|optee_os|BL31: v|v[0-9]\.[0-9]+\(release\)|NOTICE:  BL3|arisc|scp_version|SCP version|Built : |TEE-CORE|3\.7\.0|commit' | sort -u | head -12
done
for d in hy300pro_h713_apctv hy350max_20260113 hy450max_mf; do echo "sunxi_version $d: $(xxd -p ~/fwdl/$d/ex/sunxi_version.fex | head -2 | tr -d '\n')"; done
