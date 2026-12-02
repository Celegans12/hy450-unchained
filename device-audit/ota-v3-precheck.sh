#!/system/bin/sh
# Read-only: hashes of the live slot-a boot/env/Reserve0/vendor_boot/dtbo for comparison with OTA v3 inputs.
B=/dev/block/by-name
for p in boot_a vendor_boot_a dtbo_a env_a env_b Reserve0_a Reserve0_b bootloader_a; do
  [ -e $B/$p ] && echo "$p $(sha256sum $B/$p | cut -d' ' -f1) $(blockdev --getsize64 $B/$p 2>/dev/null)"
done
getprop ro.boot.slot_suffix; getprop ro.build.display.id
magisk -v
