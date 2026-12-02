#!/bin/bash
J=~/fwdl/hy350max_20260113/work/tree/system_a/system
for f in ytb.sh runin.sh start_app.sh fix_traceing preloaddata preloaddata_restorecon sysinfod.sh dragonservice monkey_monitor license_file_copytosdcard.sh cp_oem_config.sh; do
  p=$J/bin/$f; [ -e $p ] || { echo "==== $f: ABSENT"; continue; }
  echo "==== $f: $(file -b $p | cut -c1-70) $(stat -c %s $p)"
  if file -b $p | grep -q text; then cat $p; else strings -n 6 $p | grep -iE 'http|/system|/data|/sdcard|setprop|pm |am |su|chmod|insmod|\.sh' | head -25; fi
done
echo "==== runin_config"; ls -la $J/etc/runin_config; find $J/etc/runin_config -type f | head; for f in $(find $J/etc/runin_config -type f | head -5); do echo "-- $f"; head -40 $f; done
echo "==== build props"; grep -E 'ro.build.(type|tags|fingerprint|display.id|version.security_patch|version.release)|ro.debuggable|ro.adb.secure|ro.secure|persist.sys.usb|ro.product.(model|name|device|board)|hotack|htc' $J/build.prop
grep -hE 'ro.build.type|ro.debuggable|ro.adb.secure|ro.product|hotack|htc|selinux|persist' ~/fwdl/hy350max_20260113/work/tree/vendor_a/build.prop ~/fwdl/hy350max_20260113/work/tree/product_a/etc/build.prop 2>/dev/null | head -60
echo "==== su domain in sepolicy?"; grep -c '(type su)' $J/etc/selinux/plat_sepolicy.cil; grep -m3 'typeattributeset.*\bsu\b' $J/etc/selinux/plat_sepolicy.cil | cut -c1-200
