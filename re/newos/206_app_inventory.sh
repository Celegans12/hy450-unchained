#!/system/bin/sh
# Device (root): what is installed on our build, how big, and what runs (2026-12-11). Read-only.
echo "== system/product/system_ext apps (size of the apk dir)"
for d in /system/app /system/priv-app /product/app /product/priv-app /system_ext/app /system_ext/priv-app /vendor/app; do
  for a in $d/*; do [ -d "$a" ] && echo "$(du -sk $a | cut -f1) KB  $a"; done
done | sort -rn | head -45
echo "== third-party / updated apps (data)"
pm list packages -3 -f | sed 's/package://' | head -30
echo "== running processes by memory (PSS, top 25)"
dumpsys meminfo -c | grep -E "^proc," | sort -t, -k5 -rn | head -25 | awk -F, '{printf "%7d KB  %s\n", $5, $3}'
echo "== totals"; cat /proc/meminfo | grep -E "MemTotal|MemAvailable|SwapTotal|SwapFree"
df -h /system /product /data 2>/dev/null
