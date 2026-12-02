#!/bin/bash
# Follow-up: system rc diffs, vendor dbgserver, hotel trigger, preinstall.rc, toofifi/USBCast, CloseDialog DeepSeek key.
W=~/fwdl/h713_20250922_gd/work; T=$W/tree; L=~/ota-work/tree/july
for f in etc/init/hw/init.rc etc/init/init.wireless.property.rc etc/init/preinstall.rc; do echo "######## system/$f"; diff $L/system/system/$f $T/system_a/system/$f; done
echo "== vendor dbgserver"; for p in bin/dbgserver etc/init/dbgserver.rc; do echo "$p $(sha256sum $L/vendor/$p | cut -c1-12) $(sha256sum $T/vendor_a/$p | cut -c1-12)"; done
echo "== hotel/replace_file/license triggers in init.rc sep"; grep -n -B2 -A3 -E 'hotel|replace_file|license_file|cp_oem_config|remove_oem_app|preinstall' $T/system_a/system/etc/init/hw/init.rc | head -60
echo "== CloseDialog deepseek/mic"; for a in $L/product/app/CloseDialog_QZ/CloseDialog_QZ.apk $T/product_a/app/CloseDialog_QZ/CloseDialog_QZ.apk; do echo "-- $a"; unzip -p $a 'classes*.dex' | strings -n 8 | grep -ciE 'deepseek'; aapt dump permissions $a | grep -cE 'RECORD_AUDIO|INTERNET'; done
echo "== StoreOS / OTA endpoints"; for a in product_a/app/StoreOs_QZ/StoreOs_QZ.apk product_a/app/HtcOtaUpdate_QZ/HtcOtaUpdate_QZ.apk; do echo "-- $a"; unzip -p $T/$a 'classes*.dex' | strings -n 8 | grep -oE 'https?://[A-Za-z0-9./:_-]+' | sort -u | head -12; done
echo "== toofifi endpoints/update"; unzip -p $T/product_a/app/HanYingH713TVApp_HY/HanYingH713TVApp_HY.apk 'classes*.dex' | strings -n 8 | grep -oE 'https?://[A-Za-z0-9./:_-]+' | sort -u | head -15
echo "== SELinux/hosts/apex unchanged check"; for p in system_a/system/etc/selinux/plat_sepolicy.cil vendor_a/etc/selinux/precompiled_sepolicy vendor_a/etc/selinux/vendor_sepolicy.cil system_a/system/etc/hosts; do q=${p/system_a/system}; q=${q/vendor_a/vendor}; echo "$p $(sha256sum $L/$q | cut -c1-12) $(sha256sum $T/$p | cut -c1-12)"; done
echo "== apps present only in one (dirs)"; diff <(ls $L/product/app $L/product/priv-app $L/system/system/app $L/system/system/priv-app) <(ls $T/product_a/app $T/product_a/priv-app $T/system_a/system/app $T/system_a/system/priv-app)
