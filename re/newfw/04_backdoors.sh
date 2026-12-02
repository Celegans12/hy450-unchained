#!/bin/bash
# Backdoor / root-path presence in Jan-2026 vs July-2025 trees. Read-only.
J=~/fwdl/hy350max_20260113/work/tree; L=~/ota-work/tree/july
W=~/fwdl/hy350max_20260113/work
echo "== files by name"
for n in wifi qw systemmixservice dbgserver hotel_server.sh replace_file.sh appsdisable preinstall gmsopt qw.rc systemmix.rc dbgserver.rc; do
  for t in $J $L; do find $t -name "$n" -not -path '*/proc/*' 2>/dev/null | while read f; do echo "$n | ${f#$HOME/} | $(sha256sum "$f"|cut -c1-12) | $(stat -c %s "$f")"; done; done
done
echo "== setuid/setgid in jan system_a/vendor_a images (debugfs)"
for img in system_a vendor_a product_a; do
  debugfs -R "ls -p /" $W/lp/$img.img >/dev/null 2>&1 || continue
done
for p in /system/bin/wifi /system/bin/qw /system/bin/systemmixservice /system/bin/hotel_server.sh /system/bin/replace_file.sh /system/bin/su /system/xbin/su; do
  echo "$p: $(debugfs -R "stat $p" $W/lp/system_a.img 2>/dev/null | grep -m1 -o 'Mode: *[0-7]*')"
done
echo "== find any setuid via fs_config in jan (debugfs listing of /system/bin modes 4xxx/6xxx)"
debugfs -R "ls -l /system/bin" $W/lp/system_a.img 2>/dev/null | awk '$2 ~ /^1[0-7]?[4-7][0-7][0-7][0-7]$/ || $2 ~ /^10[4-7]/ {print}' | head
debugfs -R "ls -l /system/bin" $W/lp/system_a.img 2>/dev/null | awk '{m=$2; if (length(m)>=6 && substr(m,length(m)-3,1)>=2) print}' | head
debugfs -R "ls -l /bin" $W/lp/vendor_a.img 2>/dev/null | awk '{m=$2; if (length(m)>=6 && substr(m,length(m)-3,1)>=2) print}' | head
echo "== rc keyword hits (jan)"
grep -rlsE 'hotel|replace_file|qw|systemmix|dbgserver|appsdisable|preinstall|gmsopt|mmcblk0|hotack' $J --include='*.rc' 2>/dev/null
echo "== rc keyword hits (jul)"
grep -rlsE 'hotel|replace_file|qw|systemmix|dbgserver|appsdisable|preinstall|gmsopt|mmcblk0|hotack' $L --include='*.rc' 2>/dev/null
echo "== ueventd mmcblk / 0666 block (jan)"
for f in $(find $J -name 'ueventd*.rc'); do echo "-- ${f#$J/}"; grep -nE 'mmcblk|block|0666 ' $f | grep -E 'mmcblk|block' | head -20; done
echo "== ueventd mmcblk (jul)"
for f in $(find $L -name 'ueventd*.rc'); do echo "-- ${f#$L/}"; grep -nE 'mmcblk' $f | head; done
