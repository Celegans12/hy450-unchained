#!/bin/bash
I=<project>/re/bootloader/work/items
O=<project>/re/secure
cd $O
for f in boot_package_monitor boot_package_optee boot_package_scp feb_pkg_scp; do
  strings -n 6 $I/$f.bin > str_$f.txt; echo "$f: $(wc -l < str_$f.txt) strings"
done
cmp -l $I/boot_package_monitor.bin $I/feb_pkg_monitor.bin | wc -l
cmp -l $I/boot_package_optee.bin $I/feb_pkg_optee.bin | wc -l
cmp -l $I/boot_package_scp.bin $I/feb_pkg_scp.bin | wc -l
xxd $I/boot_package_monitor.bin | head -8
xxd $I/boot_package_optee.bin | head -8
xxd $I/boot_package_scp.bin | head -8
ls -l ~/ota-work/vendorlibs/lib/optee_armtz ~/ota-work/tree/old/vendor/lib/optee_armtz ~/ota-work/vendorlibs/bin ~/ota-work/vendorlibs/lib | head -60
md5sum ~/ota-work/*/lib/optee_armtz/*.ta ~/ota-work/tree/*/vendor/lib/optee_armtz/*.ta ~/ota-work/re-display/ta/*.ta
