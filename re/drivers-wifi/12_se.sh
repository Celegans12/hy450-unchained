#!/bin/bash
S=~/ota-work/julyx/vendor/etc/selinux
ls $S
grep -hE "sunxi-wlan|rf-ctrl|aic-bsp|addr_mgt|rfkill|bluetooth/sleep|mtty|aicbt|rtkbt|ttyS1|ttyBT|wireless_hwinfo|dom2reg|wl_info|net/rtl|proc_bluetooth" $S/*.cil $S/*contexts* 2>/dev/null | head -40
echo "== types used in allow rules for these"
for t in $(grep -hE "sunxi-wlan|rf-ctrl|aic-bsp|addr_mgt|bluetooth/sleep" $S/*.cil $S/*contexts* 2>/dev/null | grep -oE "object_r [a-z_0-9]+|u:object_r:[a-z_0-9]+" | sed -E 's/.*[ :]//' | sort -u); do echo "-- $t"; grep -hE "allow [a-z_0-9]+ $t |allow [a-z_0-9]+ \($t\)|\b$t\b.*(write|open)" $S/*.cil | head -12; done
