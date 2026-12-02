#!/bin/bash
for f in ~/ota-work/tree/july/vendor/lib/libbt-aic.so ~/fwdl/hy450max_mf/work/tree/vendor_a/lib/libbt-aic.so ~/ota-work/tree/july/vendor/lib/libwifi-hal-aic.so ~/fwdl/hy450max_mf/work/tree/vendor_a/lib/libwifi-hal-aic.so; do
 echo "== ${f#$HOME/}"; strings -n 4 $f | grep -E '^v?[0-9]+\.[0-9]+(\.[0-9]+)+[a-z0-9._-]*$|20[12][0-9][01][0-9][0-3][0-9]|aicbt|fw_patch|\.bin' | sort -u | head -12 | tr '\n' '|'; echo
 echo "  NEEDED: $(readelf -d $f | awk '/NEEDED/{print $NF}' | tr -d '[]' | tr '\n' ' ')"
done
diff ~/ota-work/tree/july/vendor/etc/bluetooth/bt_vendor.conf ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/bluetooth/bt_vendor.conf
