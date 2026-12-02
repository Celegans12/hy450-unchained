cd ~/ota-work/julyx/fwjadx/services/sources/com/android/server/policy
grep -n "power_class\|power_package" PhoneWindowManager.java
n=$(grep -n "persist.sys.power_class" PhoneWindowManager.java | head -1 | cut -d: -f1)
sed -n "$((n-25)),$((n+25))p" PhoneWindowManager.java
