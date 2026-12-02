#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
sed -n 3385,3482p $P
