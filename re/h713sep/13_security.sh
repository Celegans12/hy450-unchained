#!/bin/bash
# Security-relevant: rc diffs, backdoor hashes/modes, preinstall, adbd, sepolicy, hosts, app versions + permissions.
W=~/fwdl/h713_20250922_gd/work; T=$W/tree; L=~/ota-work/tree/july; O=<project>/re/h713sep/out
echo "== backdoor files (jul | sep)"
for p in system/system/bin/wifi system/system/bin/qw system/system/etc/init/qw.rc system/system/bin/systemmixservice system/system/etc/init/systemmix.rc system/system/bin/dbgserver system/system/etc/init/dbgserver.rc system/system/bin/hotel_server.sh system/system/bin/replace_file.sh system/system/bin/preinstall system/system/bin/runin.sh system/system/etc/init/runin.rc system/system/etc/hosts system/system/bin/set_fan_power system/system/apex/com.android.adbd.apex system/system/apex/com.android.adbd; do
  a=$L/${p}; b=$T/${p/system\//system_a/}; b=${b/vendor\//vendor_a/}
  ha=$( [ -f $a ] && sha256sum $a | cut -c1-12 || ([ -d $a ] && echo dir || echo -)); hb=$( [ -f $b ] && sha256sum $b | cut -c1-12 || ([ -d $b ] && echo dir || echo -)); echo "$p $ha $hb"; done
echo "-- modes in Sep system image (debugfs)"; for p in /system/bin/wifi /system/bin/qw /system/bin/systemmixservice /system/bin/dbgserver /system/bin/hotel_server.sh /system/bin/replace_file.sh; do echo "$p $(debugfs -R "stat $p" $W/lp/system_a.img 2>/dev/null | grep -m1 -oE 'Mode: *[0-7]+') uid $(debugfs -R "stat $p" $W/lp/system_a.img 2>/dev/null | grep -m1 -oE 'User: *[0-9]+')"; done
echo "-- adbd hotack"; for b in $(find $T/system_a -path '*adbd*' -name adbd -type f) ; do echo "$b"; strings -n 6 $b | grep -iE 'hotack|adb.root'; done
find $T/system_a/system/apex -name '*adbd*' | head
echo "== rc diffs"
for f in system/etc/init/hw/init.rc system/etc/init/init.wireless.property.rc; do echo "######## $f"; diff $L/system/system/$f $T/system_a/system/$f; done
for f in etc/init/hw/init.tv_input.rc etc/init/init.gpu.property.rc etc/init/init.wireless.property.rc default.prop odm/etc/build.prop; do echo "######## vendor/$f"; diff $L/vendor/$f $T/vendor_a/$f; done
echo "######## system/etc/prop.default"; diff $L/system/system/etc/prop.default $T/system_a/system/etc/prop.default
echo "######## product build.prop"; diff $L/product/build.prop $T/product_a/build.prop
echo "######## rc keyword hits sep"; grep -rlsE 'hotel|replace_file|qw|systemmix|dbgserver|preinstall|runin|hotack|ytb|fifo_server|sid_efuse' $T --include='*.rc'
echo "== sepolicy files changed?"; grep -iE 'sepolicy|selinux|_contexts|\.cil' $O/02_filediff_*.txt || echo none
echo "== preinstall strings diff"; diff <(strings -n 6 $L/system/system/bin/preinstall | sort -u) <(strings -n 6 $T/system_a/system/bin/preinstall | sort -u)
echo "== init strings diff"; diff <(strings -n 8 $L/system/system/bin/init | grep -E '^[ -~]+$' | grep -E '[a-z]{4}' | sort -u) <(strings -n 8 $T/system_a/system/bin/init | grep -E '[a-z]{4}' | sort -u) | grep '^[<>]' | head -30
echo "== app versions (jul -> sep)"
for f in $(grep -hE '\.apk$' $O/02_filediff_product.txt $O/02_filediff_system.txt | sed 's#^\./##'); do
  if [ -f $T/product_a/$f ]; then a=$L/product/$f; b=$T/product_a/$f; else a=$L/system/$f; b=$T/system_a/$f; fi
  va=$(aapt dump badging $a 2>/dev/null | grep -m1 -oE "package: name='[^']+' versionCode='[^']*' versionName='[^']*'"); vb=$(aapt dump badging $b 2>/dev/null | grep -m1 -oE "versionCode='[^']*' versionName='[^']*'")
  echo "$(basename $f): $va -> $vb"
  diff <(aapt dump permissions $a 2>/dev/null | grep -oE "name='[^']+'" | sort -u) <(aapt dump permissions $b 2>/dev/null | grep -oE "name='[^']+'" | sort -u) | grep '^[<>]' | sed 's/^/    /'
done
echo "== removed/added product etc"; for f in etc/menuspec.ini etc/pcba_config.ini; do echo "-- $f"; head -30 $T/product_a/$f; done
