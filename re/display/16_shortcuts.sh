#!/bin/bash
L=~/ota-work/apctv/lp; W=~/ota-work/re-display
debugfs -R "dump /system/shortcuts.config $W/shortcuts.config" $L/system_a.img 2>/dev/null
grep -oE '"manualKeystone[A-Za-z]*" *: *[0-9]+' $W/shortcuts.config
unzip -p $W/MagcubicOS.apk 'classes*.dex' | strings -n 6 | grep -iE 'manualKeystone|minH_size|shortcuts.config' | sort -u | head
