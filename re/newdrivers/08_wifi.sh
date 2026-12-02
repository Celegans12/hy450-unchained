#!/bin/bash
# AIC8800: modules, firmware blobs (hashes/versions), BT/Wi-Fi HAL libs, config, across 4 builds.
O=<project>/re/newdrivers/wifi; mkdir -p $O
declare -A V M
V[ours]=~/ota-work/tree/july/vendor; M[ours]="$HOME/ota-work/vendorlibs/lib/modules"
V[h713may]=~/fwdl/hy300pro_h713_apctv/drv/tree/vendor_a; M[h713may]="${V[h713may]}/lib/modules"
V[h726jan]=~/fwdl/hy350max_20260113/work/tree/vendor_a; M[h726jan]="$HOME/fwdl/hy350max_20260113/work/tree/vendor_dlkm_a/lib/modules"
V[h726apr]=~/fwdl/hy450max_mf/work/tree/vendor_a; M[h726apr]="$HOME/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules"
for k in ours h713may h726jan h726apr; do
  echo "################ $k"
  for m in aic8800_bsp aic8800_fdrv aic8800_btlpm; do f=${M[$k]}/$m.ko; [ -f $f ] || f=$(find ${M[$k]} -name $m.ko | head -1)
    echo "$m: $(sha256sum $f | cut -c1-12) $(stat -c%s $f) ver=$(modinfo -F version $f) srcver=$(modinfo -F srcversion $f)"
    strings -n 4 $f | grep -E '\.bin$|fmacfw|fw_patch|_patch|\.txt$|aic_userconfig|firmware|FW_PATH|aic8800d80|aic8800dc|aic8800d|release|RELEASE|v[0-9]+\.[0-9]+\.[0-9]+' | sort -u > $O/${k}_${m}_strs.txt
  done
  echo "-- firmware files"
  find ${V[$k]}/etc/firmware ${V[$k]}/firmware -type f 2>/dev/null | sort | while read f; do echo "$(sha256sum "$f"|cut -c1-12) $(stat -c%s "$f") ${f#${V[$k]}/}"; done > $O/${k}_fw.txt
  wc -l < $O/${k}_fw.txt; grep -iE 'aic|fmac|patch|bt|wifi' $O/${k}_fw.txt | grep -vE '\.(ko)$' | head -80
  echo "-- BT/WiFi HAL libs"
  for f in $(find ${V[$k]} \( -iname 'libbt*aic*' -o -iname 'libbt-vendor*' -o -name 'libwifi-hal*' -o -iname '*wifi*hal*' -o -iname 'libhwinfo*' -o -iname '*bluetooth*service*' -o -iname 'android.hardware.wifi@*service*' -o -iname 'android.hardware.wifi-service*' \) -type f | sort); do
     echo " $(sha256sum $f|cut -c1-12) $(stat -c%s $f) ${f#${V[$k]}/} :: $(strings -n 6 $f | grep -iE 'aic[a-z_]*(ver|version)|libbt.*ver|BTVENDOR|Version|v[0-9]+\.[0-9]+(\.[0-9]+)?_?[0-9a-z]*' | grep -viE 'getVersion|hidl|android\.hardware|@[0-9]' | sort -u | head -4 | tr '\n' '|')"; done
  find ${V[$k]}/etc -maxdepth 2 \( -iname '*aic*' -o -iname 'bt_vendor.conf' -o -iname 'wpa_supplicant*.conf' -o -iname 'wifi*' \) | sed "s|${V[$k]}/||"
done
