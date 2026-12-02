#!/bin/bash
for p in ~/ota-work/re-display/bp/boot_package.fex ~/fwdl/hy300pro_h713_apctv/drv/img/boot_package.fex ~/fwdl/hy450max_mf/drv/img/boot_package.fex; do
 echo "== ${p#$HOME/}"; strings -n 5 $p | grep -E '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9a-z-]+)?$|optee_os|-g[0-9a-f]{7,}|v[12]\.[0-9]+\(|BL31|bl31|sun50iw1[25]|Built : |GCC|gcc version|clang' | sort -u | head -15
done
