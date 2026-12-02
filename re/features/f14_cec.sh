#!/bin/bash
cd ~/ota-work/julyx
echo "== hdmi features / cec HAL"
grep -rl -i "hdmi.cec" vendor/etc/permissions system/etc/permissions product/etc/permissions 2>/dev/null
find vendor system product -iname "*cec*" 2>/dev/null | head -20
grep -n -i -E "cec|hdmi" vendor.allprops vendor.build.prop system.build.prop product.build.prop 2>/dev/null | head -30
echo "== vintf cec"
grep -rn -i -B2 -A4 "tv.cec" vendor/etc/vintf/manifest.xml vendor/etc/vintf/manifest/*.xml 2>/dev/null | head -30
echo "== init cec"
grep -rn -i "cec" vendor/etc/init/*.rc 2>/dev/null | head
