#!/bin/bash
# Third column: HY450 Max Apr-2026 (community re-upload) vs HY350 Max Jan-2026. Read-only.
J=$HOME/fwdl/hy350max_20260113/work/tree; M=$HOME/fwdl/hy450max_mf/work/tree; L=$HOME/ota-work/tree/july
O=<project>/re/newfw/out
cd $M; find . -name '*.apk' | sort | while read f; do b=$(aapt dump badging "$f" 2>/dev/null | head -1)
  p=$(echo "$b" | grep -o "name='[^']*'" | head -1 | cut -d\' -f2); vc=$(echo "$b" | grep -o "versionCode='[^']*'" | cut -d\' -f2); vn=$(echo "$b" | grep -o "versionName='[^']*'" | cut -d\' -f2)
  su=$(aapt dump xmltree "$f" AndroidManifest.xml 2>/dev/null | grep -m1 sharedUserId | grep -o '"[^"]*"' | tr -d '"'); echo "$f|$p|$vc|$vn|$su"; done > $O/apks_hy450apr26.txt
echo "== apk set diff (pkg|vc|vn) jan350 vs apr450"; diff <(cut -d'|' -f2-4 $O/apks_jan26.txt | sort) <(cut -d'|' -f2-4 $O/apks_hy450apr26.txt | sort)
echo "== build"; grep -E 'ro.build.(display.id|version.security_patch|type)|ro.product.(system.)?(model|device)|ro.debuggable' $M/system_a/system/build.prop
grep -hE 'deviceName|modelName|persist.sys.(keystone|touch|camchk|motor)|ro.product.vendor' $M/vendor_a/build.prop | head -20
echo "== backdoor files sha (jan350 | apr450)"
for f in system_a/system/bin/qw system_a/system/bin/systemmixservice vendor_a/bin/dbgserver system_a/system/bin/hotel_server.sh system_a/system/bin/replace_file.sh system_a/system/bin/appsdisable system_a/system/bin/preinstall system_a/system/bin/gmsopt system_a/system/bin/runin.sh system_a/system/bin/ytb.sh system_a/system/etc/hosts system_a/system/etc/init/hw/init.rc vendor_a/etc/ueventd.rc system_a/system/bin/wifi; do
  echo "$f | $(sha256sum $J/$f 2>/dev/null | cut -c1-12) | $(sha256sum $M/$f 2>/dev/null | cut -c1-12)"; done
echo "== init.rc diff"; diff $J/system_a/system/etc/init/hw/init.rc $M/system_a/system/etc/init/hw/init.rc
echo "== rc file list diff"; diff <(cd $J; find . -name '*.rc' | sort) <(cd $M; find . -name '*.rc' | sort)
echo "== ueventd mmcblk0"; grep -n 'mmcblk0 ' $M/vendor_a/etc/ueventd.rc
echo "== vendor_boot cmdline"; strings -n 8 $HOME/fwdl/hy450max_mf/ex/vendor_boot.fex | grep -m1 androidboot
echo "== magisk in boot.fex"; grep -ac -i magisk $HOME/fwdl/hy450max_mf/ex/boot.fex; grep -a IMAGEWTY -c $HOME/fwdl/hy450max_mf/work/imglist.txt; grep -aE 'init_boot|boot.fex' $HOME/fwdl/hy450max_mf/work/imglist.txt
echo "== framework hook strings"; mkdir -p /tmp/m450; rm -rf /tmp/m450/*; unzip -q -o $M/system_a/system/framework/services.jar '*.dex' -d /tmp/m450/s; unzip -q -o $M/system_a/system/framework/framework.jar '*.dex' -d /tmp/m450/f
strings -n6 /tmp/m450/*/*.dex | grep -oE 'com\.htc\.(hotel_server_run|set_fan_power|replace_ok)|grant_permission_apps|PermissionsReview_whitelist|AppAliveTime' | sort | uniq -c
strings -n6 $M/system_a/system/apex/com.android.adbd/bin/adbd | grep hotack
echo "== config dirs diff (vendor etc tvconfig/display, product etc, camprjspe)"
for d in vendor_a/etc/tvconfig vendor_a/etc/display product_a/etc; do diff -rq $J/$d $M/$d; done
cmp $J/system_a/system/camprjspe.ini $M/system_a/system/camprjspe.ini && echo camprjspe same
