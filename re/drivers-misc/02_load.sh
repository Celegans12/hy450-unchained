#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
V=~/ota-work/julyx/vendor
O=<project>/re/drivers-misc
{
echo "== modules.load"; cat $M/modules.load
echo "== modules.dep"; cat $M/modules.dep
echo "== modules.softdep"; cat $M/modules.softdep
echo "== modules.alias"; cat $M/modules.alias
echo "== rc grep (insmod/modprobe/module names)"
grep -rnE "insmod|modprobe|gslX680|xvatouch|init-input|init_input|stk3x1x|hall|gspca|logger|incrementalfs|vatouch" $V --include='*.rc' 2>/dev/null
echo "== any file referencing modules"
grep -rlE "gslX680|xvatouch|stk3x1x|hall_sensor|gspca_main|incrementalfs" $V 2>/dev/null | head -30
echo "== ueventd"
find $V -name 'ueventd*.rc' -exec sh -c 'echo "--- $1"; cat "$1"' _ {} \;
echo "== keylayouts"
find $V -name '*.kl' -o -name '*.idc' | head -50
ls ~/ota-work/ ; ls ~/ota-work/julyx
} > $O/02_load.txt 2>&1
