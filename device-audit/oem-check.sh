#!/system/bin/sh
# Read-only: /oem contents, keylayouts used by the BT remote, recent /oem writes.
echo "== /oem tree (mtime newest first)"
ls -laRt /oem 2>/dev/null | head -80
echo "== BT remote keylayout"
cat /oem/usr/keylayout/Vendor_1d5a_Product_c081.kl
echo "== factory/test keys in /oem keylayouts"
grep -nE "FACTORY|CLR_DATA|PRJ_TEST|STRESS|PIC_TEST|AGING|FAC_" /oem/usr/keylayout/*.kl
echo "== files under /oem modified in the last 3 days"
find /oem -mtime -3 2>/dev/null
echo "== processes with /oem files open"
for p in /proc/[0-9]*; do l=$(ls -l $p/fd 2>/dev/null | grep -o '/oem/[^ ]*' | sort -u | tr '\n' ' '); [ -n "$l" ] && echo "$(cat $p/comm) -> $l"; done
echo "== init scripts that read or write /oem"
grep -rn "/oem" /system/etc/init /vendor/etc/init /system/etc/init/hw 2>/dev/null | head -30
echo "== customer.prop import"
grep -rn "customer.prop" /system/etc/init /vendor/etc/init /system/etc/init/hw /system/etc/prop.default 2>/dev/null | head
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp) screensave=$(getprop htc.screensave.running)"
