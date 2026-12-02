#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=./services/sources/com/android/server/policy/PhoneWindowManager.java
sed -n 935,1140p $P
echo =======
sed -n 2685,2720p $P
echo =======
sed -n 2820,2880p $P
echo =======
sed -n 8060,8210p $P
