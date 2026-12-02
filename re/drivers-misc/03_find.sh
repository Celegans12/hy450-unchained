#!/bin/bash
cd ~/ota-work
O=<project>/re/drivers-misc
{
echo "== modprobe / modules.load users"
grep -rnE "modprobe|modules\.load|load_modules|insmod" julyx/vendor julyx/system 2>/dev/null --include='*.rc' --include='*.sh' | grep -v "^Binary" | head -40
grep -rlE "modules\.load" julyx/vendor/bin julyx/vbin 2>/dev/null | head
echo "== camera rc"; cat julyx/vendor/etc/init/init.camera.rc
echo "== input rc"; cat julyx/vendor/etc/init/init.input.rc
echo "== ueventd files"
find . -name 'ueventd*.rc' 2>/dev/null | head
echo "== kl/idc files"
find . \( -name '*.kl' -o -name '*.idc' \) 2>/dev/null | grep -v '/system/usr/keylayout/Vendor_' | head -60
} > $O/03_find.txt 2>&1
