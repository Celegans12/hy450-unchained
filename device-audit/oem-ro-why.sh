#!/system/bin/sh
# Read-only: why did the /oem read-only remount not happen on this boot?
grep " /oem" /proc/mounts
echo "== magisk log (post-fs-data)"; grep -iE "hy450|oem|post-fs|module" /cache/magisk.log /data/adb/magisk.log 2>/dev/null | tail -20
echo "== kernel log around /oem"; dmesg | grep -iE "oem|media_data|mmcblk0p23|FAT-fs|vfat" | tail -15
echo "== open files under /oem"
for p in /proc/[0-9]*; do l=$(ls -l $p/fd 2>/dev/null | grep -o '/oem/[^ ]*' | sort -u | tr '\n' ' '); [ -n "$l" ] && echo "$(cat $p/comm) -> $l"; done
echo "== try now (read-only probe of the reason)"; mount -o remount,ro /oem 2>&1; grep " /oem " /proc/mounts | cut -d' ' -f4 | cut -d, -f1
