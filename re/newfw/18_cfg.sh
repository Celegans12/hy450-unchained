#!/bin/bash
J=$HOME/fwdl/hy350max_20260113/work/tree; M=$HOME/fwdl/hy450max_mf/work/tree; L=$HOME/ota-work/tree/july; W=$HOME/fwdl/hy450max_mf/work
echo "== product build.prop diff jan350 vs apr450"; diff $J/product_a/etc/build.prop $M/product_a/etc/build.prop
echo "== apr450 init_boot magisk"; python3 -I <project>/device-audit/awimg_list.py $HOME/fwdl/hy450max_mf/HY450MAX_Root.img $W/v init_boot.fex vendor_boot.fex boot.fex Vboot.fex Vinit_boot.fex >/dev/null
grep -ac -i magisk $W/v/init_boot.fex; sha256sum $W/v/*.fex $HOME/fwdl/hy350max_20260113/work/vA/{boot,init_boot,vendor_boot}.fex | cut -c1-16,66-
echo "== config inventory: july H713 vs jan H726"
for d in etc/tvconfig etc/display; do echo "-- vendor/$d"; diff <(cd $L/vendor/$d 2>/dev/null && find . -type f | sort) <(cd $J/vendor_a/$d && find . -type f | sort) | head -40; done
echo "-- camprjspe.ini jul vs jan"; diff <(tr -d '\r' < $L/system/system/camprjspe.ini) <(tr -d '\r' < $J/system_a/system/camprjspe.ini) | head -40
echo "-- panel_config jul vs jan"; diff <(tr -d '\r' < $(find $L/vendor -name panel_config.ini | head -1)) <(tr -d '\r' < $J/vendor_a/etc/tvconfig/panel_config/panel_config.ini) | head -40
echo "-- product etc config.ini jul vs jan"; ls $L/product/etc; diff <(tr -d '\r' < $L/product/etc/config.ini 2>/dev/null) <(tr -d '\r' < $J/product_a/etc/config.ini) | head -40
echo "-- jan vendor/etc root listing"; ls $J/vendor_a/etc | tr '\n' ' '
