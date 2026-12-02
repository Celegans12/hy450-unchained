#!/bin/bash
T=~/ota-work/tree/july
cat $T/vendor/etc/external_camera_config.xml | grep -v "^\s*<!--" | head -40
grep -rl -i "camera" $T/vendor/etc/permissions $T/system/system/etc/permissions 2>/dev/null
grep -rh -i "feature name" $T/vendor/etc/permissions/*.xml | sort -u | head -60
grep -rn "android.hardware.camera.provider" $T/vendor/etc/vintf/manifest.xml | head; grep -n -A6 "camera.provider" $T/vendor/etc/vintf/manifest.xml | head -20
ls $T/vendor/lib/hw | grep -i -E "usb|camera"
