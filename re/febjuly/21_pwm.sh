cd ~/ota-work
J=julyx/fwjadx/services/sources/com/android/server/policy/PhoneWindowManager.java
M=jadx/new/services/sources/com/android/server/policy/PhoneWindowManager.java
grep -n 'persist.screenoff.enable\|"keystone"' $J
for p in $(grep -n 'persist.screenoff.enable\|"keystone"' $J | cut -d: -f1); do sed -n "$((p-12)),$((p+10))p" $J; echo -----; done
wc -l $J $M
grep -c 'sendBroadcast\|registerReceiver' $J $M
