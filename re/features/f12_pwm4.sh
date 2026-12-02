#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
sed -n 190,240p $P | grep -n -E "static final String|String prj|sensor"
grep -n -E "prjSensorfile|prjSensorOffset|sensor_val ?=" $P | head
sed -n 7140,7160p $P
sed -n 7240,7300p $P
