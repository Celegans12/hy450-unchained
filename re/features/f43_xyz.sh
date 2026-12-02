#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
L=$(grep -n "int\[\] get_xyz_intVal" $P | cut -d: -f1); sed -n "${L},$((L+25))p" $P
