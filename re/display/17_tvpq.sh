#!/bin/bash
D=~/ota-work/vendorlibs
for f in lib/libtvpq.so bin/hw/tvserver lib/libmips.so lib/libdisplayd.so bin/loadmips bin/dbgserver; do
 echo "=== $f"; strings -n 5 $D/$f | grep -iE 'Reserve0|/mnt/|\.ini|\.TSE|display\.bin|LogoReg|/dev/mips|mipsloader|ProjectID|panel_config|prj_mode|COLOR_TEMP|gamma|sharp|persist\.' | sort -u | head -45
done
