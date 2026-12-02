#!/system/bin/sh
# Read-only: what loads /oem/customer.prop, and how /oem is mounted.
for f in /system/bin/init /system/lib/libc.so /system/lib/libandroid_runtime.so /system/lib/libbase.so; do
  grep -q "customer.prop" $f 2>/dev/null && echo "mentions customer.prop: $f"
done
strings /system/bin/init 2>/dev/null | grep -iE "customer\.prop|/oem/" | head
grep -rln "customer.prop" /system/bin /system/lib /system/framework /vendor/bin /vendor/lib 2>/dev/null | head
grep -n "oem\|media_data" /vendor/etc/fstab* /odm/etc/fstab* /system/etc/fstab* /first_stage_ramdisk/fstab* 2>/dev/null
getprop ro.miracast.name; getprop persist.sys.Channel
