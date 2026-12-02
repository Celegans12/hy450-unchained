#!/bin/bash
# Security patch fingerprints: specific AOSP fixes + SafetyNet bug-id inventory
S=~/ota-work/julyx/fwjadx/services/sources; F=~/ota-work/julyx/fwjadx/framework/sources; N=~/ota-work/julyx/native
R=<project>/re/framework
echo "## 2022-01 CVE-2021-39620 libbinder 203847542:"; strings $N/lib_libbinder.so | grep -c "^203847542$"
echo "## 2022-02 CVE-2021-39619 UsageStatsService.shouldDeleteObsoleteData:"; grep -rln "shouldDeleteObsoleteData\|getProfileOwnerOrDeviceOwnerSupervisionComponent" $S $F | head -3
echo "## 2022-05 CVE-2022-20005 PackageInstallerSession 219044664 / getInstallFlags:"; grep -rn "219044664" $S | head -2; grep -n "getInstallFlags" $F/android/content/pm/PackageInstaller.java | head -2
echo "## 2022-05 CVE-2022-20004 SliceManagerService verifyCaller after enforceOwner:"; grep -n "enforceOwner\|verifyCaller" $S/com/android/server/slice/SliceManagerService.java | head
echo "## 2023-01 CVE-2022-20456 AutomaticZenRule.MAX_STRING_LENGTH:"; grep -n "MAX_STRING_LENGTH\|getTrimmedString" $F/android/app/AutomaticZenRule.java | head -3
echo "## 2023-01 CVE-2023-20920 UsbDeviceConnection.queueRequest:"; grep -n "queueRequest\|queueIfConnectionOpen" $F/android/hardware/usb/UsbDeviceConnection.java $F/android/hardware/usb/UsbRequest.java | head -3
echo "## SafetyNet ids in Java (EventLog 0x534e4554 = 1397638484)"
grep -rhoE "(1397638484|SNET_EVENT_LOG_TAG|0x534e4554)[^\"]*\"[0-9]{8,9}\"" $S $F | grep -oE "\"[0-9]{8,9}\"" | tr -d '"' | sort -n | uniq > $R/x15_java_snet_ids.txt
wc -l < $R/x15_java_snet_ids.txt; echo "max java ids:"; tail -8 $R/x15_java_snet_ids.txt | tr '\n' ' '; echo
echo "## SafetyNet-like 9-digit ids in native libs (strings that are exactly 8-9 digits)"
for f in $N/*.so $N/bin_* ~/ota-work/julyx/apex/com.android.media/lib/extractors/*.so ~/ota-work/julyx/apex/com.android.media.swcodec/lib/*.so; do
  ids=$(strings -n 8 "$f" | grep -xE "[12][0-9]{8}|[0-9]{8}" | sort -n | uniq | tail -3 | tr '\n' ' ')
  [ -n "$ids" ] && echo "$(basename $f): $ids"
done
