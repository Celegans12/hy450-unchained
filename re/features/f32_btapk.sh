#!/bin/bash
T=~/ota-work/tree/july/system/system/app/Bluetooth
ls -la $T; ls $T/lib/* 2>/dev/null | head
TMP=$(mktemp -d); cd $TMP; unzip -q -o $T/Bluetooth.apk classes*.dex 2>/dev/null; ls
for d in classes*.dex; do strings -n 6 $d | grep -i -E "a2dp\.sink|a2dp_sink|A2dpSinkService|fan_off|isA2dpSink" | sort -u | head; done
L=$(ls $T/lib/arm/*.so 2>/dev/null | head -3); for l in $L; do echo $l; strings -n 6 $l | grep -i -E "a2dp.sink|a2dp_sink|bluetooth.a2dp" | sort -u | head; done
rm -rf $TMP
