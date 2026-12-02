#!/system/bin/sh
# Read-only: which native binaries/libraries mention /oem paths (potential writers).
for d in /vendor/bin /vendor/bin/hw /vendor/lib /vendor/lib/hw /system/bin /system/lib /system/lib/hw /product/lib /system_ext/lib; do
  for f in $d/*; do
    [ -f "$f" ] || continue
    m=$(strings "$f" 2>/dev/null | grep -oE "/oem/[A-Za-z0-9_./%-]+" | sort -u | tr '\n' ' ')
    [ -n "$m" ] && echo "$f: $m"
  done
done
echo "== /data/vendor/tvconfig"; ls -la /data/vendor/tvconfig 2>&1; ls -ld /data/vendor
