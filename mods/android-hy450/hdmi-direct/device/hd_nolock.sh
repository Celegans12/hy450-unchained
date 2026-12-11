#!/system/bin/sh
# Device (root): when did hdmirx report "no lock" (source rate outside the firmware's mode records)?
# Before 860 s = GPU path (before the composer swap), after = direct path.
dmesg > /data/local/tmp/hd/dmesg_now.txt
F=/data/local/tmp/hd/dmesg_now.txt
echo "first kernel line: $(head -1 $F | cut -c1-14)"
echo "no-lock lines before 860 s: $(grep 'no lock' $F | awk -F'[][]' '$2+0<860' | wc -l)"
echo "no-lock lines after 860 s:  $(grep 'no lock' $F | awk -F'[][]' '$2+0>=860' | wc -l)"
echo "== all rate lines"; grep -E ' Hz' $F | cut -c1-140 | tail -25
