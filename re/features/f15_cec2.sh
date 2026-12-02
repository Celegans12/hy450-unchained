#!/bin/bash
cd ~/ota-work/julyx
ls vendor/lib/hw | grep -i -E "cec|tv_input|camera|audio|sound|usb|hdmi"
cat vendor/etc/init/android.hardware.tv.cec@1.0-service.rc
cat vendor/etc/init/android.hardware.camera.provider@2.4-external-service.rc
ls vendor/etc | grep -i -E "camera|external|cec|hdmi|audio|policy|bluetooth|bt"
cat vendor/etc/permissions/tv_core_hardware.xml | grep feature
grep -i -E "arc|cec|hdmi" vendor.allprops | head -20
