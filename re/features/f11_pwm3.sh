#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
grep -n -E "get_xyz_value|get_xyz_offset|mudduToTpPx =|mInvalidChargerObserver.start|startObserving|mAngleRdRunnable =|recognizesKeystone\(String|DU_LR_V|DU_HP_V|HOSTPER|sensor_calib|gsensor_data|GsInit" $P | head -40
for f in get_xyz_value get_xyz_offset; do
 L=$(grep -n "int\[\] $f()" $P | head -1 | cut -d: -f1); [ -n "$L" ] && sed -n "${L},$((L+40))p" $P
done
L=$(grep -n "Runnable mAngleRdRunnable" $P | cut -d: -f1); [ -n "$L" ] && sed -n "${L},$((L+30))p" $P
L=$(grep -n "void recognizesKeystone" $P | cut -d: -f1); [ -n "$L" ] && sed -n "${L},$((L+20))p" $P
grep -rln "changeAisxByPanel" . | head
