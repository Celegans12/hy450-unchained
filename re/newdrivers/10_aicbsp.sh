#!/bin/bash
for m in ~/ota-work/vendorlibs/lib/modules/aic8800_bsp.ko ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules/aic8800_bsp.ko ~/ota-work/vendorlibs/lib/modules/aic8800_btlpm.ko ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules/aic8800_btlpm.ko; do
 echo "--- $m"; strings -n 4 $m | grep -E '\.bin|\.txt|aic-bsp|aic-btlpm|compatible\(|-20[0-9]{6}|firmware_path|aic8800d80/|aic8800dc/|PT_TAG|PINF|ext0|mismatch|ipc_shared|version' | grep -v '^\.L__func' | sort -u | head -60
done
echo "--- fdrv mismatch/compat strings ours"; strings -n 5 ~/ota-work/vendorlibs/lib/modules/aic8800_fdrv.ko | grep -iE 'mismatch|compat|ipc.*ver|NX_|fw.*ver|version' | sort -u | head
echo "--- fdrv param names ours vs apr"; for m in ~/ota-work/vendorlibs/lib/modules/aic8800_fdrv.ko ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules/aic8800_fdrv.ko; do modinfo -F parm $m | cut -d: -f1 | sort > /tmp/p_$(md5sum <<< $m | cut -c1-6); done; diff /tmp/p_* 
