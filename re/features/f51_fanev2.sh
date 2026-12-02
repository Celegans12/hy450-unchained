#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
L=$(grep -n "UEventObserver mBatteryObserver = new" $P | cut -d: -f1); sed -n "$((L+46)),$((L+85))p" $P | grep -v "^\s*$"
