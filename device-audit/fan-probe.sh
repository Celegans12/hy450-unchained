F=/sys/devices/platform/2009800.fan
echo "== $F"; ls -la $F; for f in $F/*; do [ -f "$f" ] && [ -r "$f" ] && echo "$(basename $f)=$(head -c 200 $f 2>/dev/null | tr '\n' ' ')"; done
ls $F/hwmon 2>/dev/null; for f in $F/hwmon/*/*; do [ -f "$f" ] && echo "$f=$(cat $f 2>/dev/null)"; done
echo "== driver"; readlink $F/driver
echo "== device tree node"; for d in $(find /proc/device-tree -maxdepth 3 -iname '*fan*' 2>/dev/null); do echo "-- $d"; for p in $d/*; do printf '%s=' "$(basename $p)"; cat $p 2>/dev/null | tr '\0' ' ' | od -An -c | head -2 | tr -s ' ' | tr '\n' ' '; echo; done; done
echo "== processes touching fan"; grep -l -iE 'fan' /vendor/etc/init/*.rc /system/etc/init/*.rc 2>/dev/null
grep -h -iE 'fan' /vendor/etc/init/*.rc /system/etc/init/*.rc 2>/dev/null | head -20
