#!/bin/bash
T=~/ota-work/tree/july
grep -rn -i "wfdsink\|wfd" $T/vendor/build.prop $T/vendor/default.prop $T/system/system/build.prop $T/product/build.prop 2>/dev/null | head
for f in $(ls $T/vendor/lib/hw/hwcomposer*.so $T/vendor/lib/*composer*.so 2>/dev/null | head -3); do echo $f; strings -n 5 $f | grep -i -E "wfdsink|hdcp" | head; done
grep -rn -i "wfdsink.enable.hdcp" /c/Users/user/projector/re/selinux/*.txt 2>/dev/null | head -3
