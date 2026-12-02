#!/system/bin/sh
# Read-only: the init.rc triggers that touch /oem, and where /oem gets mounted.
R=/system/etc/init/hw/init.rc
sed -n 760,780p $R; echo ----; sed -n 1165,1190p $R; echo ----
echo "trigger before line 773:"; grep -n "^on " $R | awk -F: '$1<773' | tail -1
echo "trigger before line 1182:"; grep -n "^on " $R | awk -F: '$1<1182' | tail -1
echo "== mount /oem lines in all rc files"
grep -rn "media_data\|/oem" /system/etc/init /vendor/etc/init 2>/dev/null | grep -iE "mount|by-name" | head
ls /vendor/etc/fstab* /fstab* /odm/etc/fstab* 2>/dev/null
grep -h "media_data\|/oem" /vendor/etc/fstab* /fstab* 2>/dev/null
echo "== /oem/etc/init exists?"; ls -la /oem/etc/init 2>&1
