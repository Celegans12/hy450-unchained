#!/bin/bash
cd ~/ota-work/julyx
B=vendor/bin/hw/android.hardware.tv.cec@1.0-service
ls -la $B; readelf -d $B 2>/dev/null | grep NEEDED
strings -n 5 $B | grep -i -E "cec|tvserver|arc|port|hdmi|/dev|vendor" | head -40
find vendor -iname "*hdmi_cec*" -o -iname "*cec*.so" | head
grep -n -E "low_ram|ro.config|ro.lmk" vendor.allprops system.build.prop product.build.prop vendor.build.prop 2>/dev/null | head
echo == audio policy
grep -n -E "include|module name|devicePort tagName|mixPort name" vendor/etc/audio_policy_configuration.xml | head -40
