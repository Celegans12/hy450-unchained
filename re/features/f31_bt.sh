#!/bin/bash
T=~/ota-work/tree/july
grep -rn -i -E "a2dp|bluetooth|fan_off|bt\." $T/vendor/build.prop $T/system/system/build.prop $T/product/build.prop $T/vendor/default.prop 2>/dev/null | head -30
ls $T/system/system/app | grep -i blue; ls $T/system/system/priv-app 2>/dev/null | grep -i blue
find $T -maxdepth 6 -iname "*bluetooth*" -path "*overlay*" 2>/dev/null | head
ls $T/vendor/overlay $T/product/overlay 2>/dev/null
