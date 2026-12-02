#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
L=$(grep -n "mCameraAutoCheckRunnale = new" $P | cut -d: -f1); sed -n "$((L+18)),$((L+50))p" $P
grep -n "mCameraAutoCheckRunnale)" $P | head -3
grep -n -E "camok|0bda|vid|pid|CameraGpio|cam_usb" $P | head -20
