#!/bin/bash
J=~/ota-work/julyx
R=$J/vendor/etc/init/hw/init.sun50iw12p1.rc
sed -n 1,80p $R | grep -n -E '^on |insmod|start|class|mali|gpu' 
echo ==== services touching graphics
grep -rn -E '^service|class |user |group ' $J/vendor/etc/init/*graphics* $J/vendor/etc/init/*composer* $J/vendor/etc/init/*gralloc* $J/vendor/etc/init/*allocator* 2>/dev/null | head -30
ls $J/vendor/etc/init/ | head -80
echo ==== system rc
find $J -name 'surfaceflinger.rc' -o -name 'bootanim.rc' -o -name 'init.rc' 2>/dev/null | head
for f in $(find $J -name 'surfaceflinger.rc' -o -name 'bootanim.rc' 2>/dev/null); do echo "-- $f"; cat $f; done
f=$(find $J -path '*etc/init/hw/init.rc' | head -1); echo "-- $f"; [ -n "$f" ] && grep -n -E '^on (late-init|post-fs-data|boot|early-boot|zygote-start)|trigger |class_start|start ' $f | head -60
echo ==== uevent mali
grep -rn mali $J/vendor/ueventd.rc $J/vendor/etc/ueventd.rc 2>/dev/null
ls $J/vendor/lib/modules 2>/dev/null | head; grep -rn -l insmod $J/vendor/etc/init 2>/dev/null
