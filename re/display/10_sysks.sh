#!/bin/bash
L=~/ota-work/apctv/lp
W=~/ota-work/re-display; mkdir -p $W; cd $W
for f in /system/lib/libsurfaceflinger.so /system/lib64/libsurfaceflinger.so /system/bin/surfaceflinger /system/lib/librenderengine.so /system/framework/services.jar /system/lib/libgui.so; do
 debugfs -R "dump $f $W/$(basename $f)" $L/system_a.img 2>/dev/null
done
ls -la $W
for f in $W/*; do echo "== $f"; strings -n 5 $f | grep -iE 'keystone|corner|trapez' | sort -u | head -40; done
