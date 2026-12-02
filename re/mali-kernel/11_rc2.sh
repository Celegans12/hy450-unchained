#!/bin/bash
J=~/ota-work/julyx
sed -n '530,545p;873,960p' $J/sys/etc/init/hw/init.rc | grep -n -E '^on|class_start|start |trigger'
grep -rn 'class_start\|early_hal' $J/vendor/etc/init $J/sys/etc/init 2>/dev/null | grep -v '^.*#' | head
sed -n 60,90p $J/vendor/etc/init/hw/init.sun50iw12p1.rc
cat $J/vendor/etc/init/init.gpu.property.rc
grep -rn -E 'mali|/dev/mali' $J/vendor/ueventd.rc 2>/dev/null; find $J -name 'ueventd*.rc' | xargs grep -n mali 2>/dev/null
