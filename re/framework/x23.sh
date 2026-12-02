#!/bin/bash
# pre-trusted adb keys + init.rc adb lines + hotack.adb.root setters
I=$HOME/ota-work/apctv/lp/system_a.img
debugfs -R "stat /adb_keys" $I 2>&1 | head -2
debugfs -R "ls -l /" $I 2>/dev/null | grep -i adb
grep -n "adb\|customer" ~/ota-work/julyx/native/etc_init_hw_init.rc | head -20
echo "## hotack.adb.root anywhere in extracted trees"
grep -rl "hotack.adb.root" ~/ota-work/julyx ~/ota-work/tree/old/vendor ~/ota-work/tree/old/system/system/etc 2>/dev/null | head
