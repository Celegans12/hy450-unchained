cd ~/ota-work/julyx/fwjadx
sed -n '225,275p' framework/sources/android/os/PrjScreen.java
echo ==== PWM 1355-1385
sed -n '1355,1385p' services/sources/com/android/server/policy/PhoneWindowManager.java
grep -n "Prj_handler = \|Prj_handler=" services/sources/com/android/server/policy/PhoneWindowManager.java | head -3
