#!/bin/bash
# AIC8800 firmware version strings and driver firmware-name/version-check strings.
O=<project>/re/newdrivers/wifi
OV=~/ota-work/tree/july/vendor/etc/firmware; JV=~/fwdl/hy350max_20260113/work/tree/vendor_a/etc/firmware; AV=~/fwdl/hy450max_mf/work/tree/vendor_a/etc/firmware
for f in aic8800d80/fmacfw_8800d80_u02.bin aic8800d80/fmacfw_8800d80_h_u02.bin aic8800d80/fw_patch_8800d80_u02.bin aic8800d80/fw_patch_8800d80_u02_ext0.bin aic8800d80/fw_patch_table_8800d80_u02.bin aic8800d80/lmacfw_rf_8800d80_u02.bin aic8800d80/aic_userconfig_8800d80.txt aic8800dc/fw_patch_8800dc_u02.bin; do
  echo "=== $f"
  for r in $OV $JV $AV; do [ -f $r/$f ] || { echo "  missing in $r"; continue; }
    echo "  [$(echo $r | grep -oE 'ota-work|hy350max|hy450max')] $(sha256sum $r/$f | cut -c1-12) $(stat -c%s $r/$f) :: $(strings -n 6 $r/$f | grep -E '20[12][0-9]|[A-Z][a-z]{2} +[0-9]{1,2} 20|git|commit|ver|V[0-9]' | head -4 | tr '\n' '|' | cut -c1-200)"; done
done
echo "=== userconfig diff (ours vs apr)"; diff $OV/aic8800d80/aic_userconfig_8800d80.txt $AV/aic8800d80/aic_userconfig_8800d80.txt
echo "=== header bytes fmacfw u02 (ours/jan/apr)"; for r in $OV $JV $AV; do xxd -l 32 $r/aic8800d80/fmacfw_8800d80_u02.bin; done
echo "=== header bytes fw_patch_table u02"; for r in $OV $AV; do xxd -l 48 $r/aic8800d80/fw_patch_table_8800d80_u02.bin; done
echo "=== driver firmware names + version/check strings"
for m in ~/ota-work/vendorlibs/lib/modules/aic8800_fdrv.ko ~/ota-work/vendorlibs/lib/modules/aic8800_bsp.ko ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules/aic8800_bsp.ko ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules/aic8800_fdrv.ko; do
  echo "--- $m"; strings -n 5 $m | grep -iE '8800d80.*(bin|txt)|_u02|fw_version|fw ver|version|mismatch|chip_rev|chip id|aicbsp|patch_table|ext0' | sort -u | head -45
done
