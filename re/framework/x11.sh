#!/bin/bash
# PWM receivers/actions, SystemServer extra services, whitelist files, provider whitelist use
S=~/ota-work/julyx/fwjadx/services/sources
F=~/ota-work/julyx/fwjadx/framework/sources
IMG=~/ota-work/apctv/lp/system_a.img
echo "### UriGrants full condition"; grep -n '"com.htc.storeos.fileprovider"' $S/com/android/server/uri/UriGrantsManagerService.java | grep -oE '"[a-z0-9_.]+"\.equals|PrjScreen[^)]*\)' | sort -u
echo "### isProviderInWhitelist / isPackageAllow* users"
grep -rn "isProviderInWhitelist\|isPackageAllowSkipReview\|isPackageAllowGrantPemission" $S $F | grep -v "public static" | cut -c1-200
echo "### whitelist files in system image"
for f in allow_skip_permissions_review.ini grant_permission_apps.ini porvider_whitelist.ini; do echo "--- /system/etc/$f"; debugfs -R "cat /system/etc/$f" $IMG 2>/dev/null; done
debugfs -R "ls -l /system/etc" $IMG 2>/dev/null | grep -iE "\.ini|whitelist|permission" 
echo "### PWM actions"
P=$S/com/android/server/policy/PhoneWindowManager.java
grep -noE '"(com\.htc|android\.intent|com\.hotack|com\.softwinner|htc|hotack|aw|com\.aw)[A-Za-z0-9_.]*"' $P | sort -t: -k2 -u | awk -F: '{print $2}' | sort | uniq -c
echo "### PWM receivers registered"
grep -n "registerReceiver\|addAction(" $P | cut -c1-200
echo "### PWM SystemProperties.set"
grep -no 'SystemProperties.set("[^"]*"' $P | sort -t'"' -k2 -u
echo "### PWM exec/Runtime/su"
grep -n "Runtime.getRuntime\|ProcessBuilder\|\"su\"\|/system/bin\|installPackage\|PackageInstaller\|pm install\|reboot\|wipe\|rebootRecovery" $P | cut -c1-200
echo "### SystemServer addService / startService non-AOSP"
grep -nE "ServiceManager.addService|startService\(|callClassMain|DexClassLoader" $S/com/android/server/SystemServer.java | grep -viE "\.class\)|_CLASS\)|ServiceManager.addService\(\"(media_router|network_management|vpn_management|connectivity|ethernet|netstats|input|window|country_detector|serial|statusbar|network_score|network_watchlist|sensor_privacy|wifi|textservices|updatelock|testharness|batterystats|power|location|clipboard|dropbox|telephony|sec_key_att_app_id_provider|search|wallpaper|audio|trust|biometric|platform_compat|adb|runtime|incident|tethering|uimode|graphicsstats)" | cut -c1-260
