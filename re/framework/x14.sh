#!/bin/bash
M=~/ota-work/jadx/new/services/sources; J=~/ota-work/julyx/fwjadx/services/sources
for f in policy/PhoneWindowManager pm/PackageManagerService accounts/AccountManagerService devicepolicy/DevicePolicyManagerService BluetoothManagerService appop/AppOpsService hdmi/HdmiControlService notification/NotificationManagerService; do
 echo "=========== $f"; diff <(sed 's/\$\$Lambda\$[A-Za-z0-9_$-]*//g' $M/com/android/server/$f.java) <(sed 's/\$\$Lambda\$[A-Za-z0-9_$-]*//g' $J/com/android/server/$f.java) | grep '^[<>]' | grep -v "JADX\|^[<>]\s*//\|^[<>]\s*$" | head -25 | cut -c1-220
done
