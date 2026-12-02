#!/bin/bash
D=~/ota-work/vendorlibs
O=<project>/re/display/out
ls $D | head; find $D -type f | wc -l
echo "=== files referencing mips/TSE/keystone"
for p in 'display.bin' 'mipsloader' 'database.TSE' 'pq_colortemp' 'panel_config' 'Reserve0' 'keystone' 'Keystone' 'warp' 'prj_mode' 'tvtop'; do
 echo "-- $p:"; grep -rlas -- "$p" $D | head -15
done
