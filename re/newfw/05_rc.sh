#!/bin/bash
J=~/fwdl/hy350max_20260113/work/tree; L=~/ota-work/tree/july
echo "== setuid/setgid files jan"; find $J -xdev -type f -perm /6000 2>/dev/null
echo "== setuid/setgid files jul"; find $L -xdev -type f -perm /6000 2>/dev/null
echo "== file type of jan preinstall/gmsopt"; file $J/system_a/system/bin/preinstall $J/system_a/system/bin/gmsopt
for f in system/bin/preinstall system/bin/gmsopt; do echo "==== diff jul->jan $f"; diff $L/system/$f $J/system_a/$f; done
echo "==== jan preinstall"; cat $J/system_a/system/bin/preinstall
for f in qw.rc systemmix.rc appsdisable.rc preinstall.rc gmsopt.rc; do echo "==== jan $f"; cat $J/system_a/system/etc/init/$f; done
echo "==== jan dbgserver.rc"; cat $J/vendor_a/etc/init/dbgserver.rc
echo "==== jan hotel_server.sh"; cat $J/system_a/system/bin/hotel_server.sh
echo "==== jan replace_file.sh"; cat $J/system_a/system/bin/replace_file.sh
echo "==== jan init.rc hits"; grep -nE -B2 -A6 'hotel|replace|qw|systemmix|dbgserver|appsdisable|preinstall|gmsopt|hotack|install_start|license_file|cp_oem' $J/system_a/system/etc/init/hw/init.rc
echo "==== jul init.rc hits"; grep -nE 'hotel|replace|qw|systemmix|dbgserver|appsdisable|preinstall|gmsopt|hotack|install_start|license_file|cp_oem' $L/system/system/etc/init/hw/init.rc
echo "==== jan init.common.rc hits"; grep -nE -B2 -A4 'hotel|replace|qw|systemmix|dbgserver|appsdisable|preinstall|gmsopt|hotack|mmcblk0' $J/vendor_a/etc/init/hw/init.common.rc
echo "==== jan usb gadget hits"; grep -nE 'hotel|replace|qw|systemmix|dbgserver|hotack|preinstall|mmcblk' $J/vendor_a/etc/init/android.hardware.usb.gadget-service.aw.rc
echo "==== all jan rc files under system/vendor/product (names)"; find $J -name '*.rc' -not -path '*/apex/*' | sed "s|$J/||" | sort > /tmp/jrc; find $L -name '*.rc' -not -path '*/apex/*' | sed "s|$L/||;s|^system/|system_a/|;s|^vendor/|vendor_a/|;s|^product/|product_a/|" | sort > /tmp/lrc; diff /tmp/lrc /tmp/jrc
