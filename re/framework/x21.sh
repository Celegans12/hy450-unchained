#!/bin/bash
# Bypass hunting: adb auth, accessibility, device admin, unknown sources, verifier, silent install
cd ~/ota-work/julyx/fwjadx
S=services/sources/com/android/server
echo "### AdbDebuggingManager: props/auto-allow"
grep -n "SystemProperties\|allowDebugging\|alwaysAllow\|ADB_KEYS\|adb_keys\|htc\|hotack" $S/adb/AdbDebuggingManager.java | head -30 | cut -c1-200
echo "### settings writes of security keys"
grep -rnE '"(enabled_accessibility_services|accessibility_enabled|install_non_market_apps|package_verifier_enable|verifier_verify_adb_installs|package_verifier_user_consent|adb_enabled|development_settings_enabled|install_unknown_apps|upload_apk_enable|adb_wifi_enabled)"' services/sources framework/sources | grep -iE "put|set" | sed 's#.*/sources/##' | cut -c1-220 | head -20
echo "### PackageManagerShellCommand / PackageInstallerService vendor bits"
grep -nE "htc|hisi|Prj|hotack|softwinner|whitelist|isPackageAllow|/oem" $S/pm/PackageManagerShellCommand.java $S/pm/PackageInstallerService.java $S/pm/PackageInstallerSession.java $S/pm/PackageManagerService.java | grep -v AwTvAudioTypes | cut -c1-220 | head
echo "### isPackageAllow / whitelist / 'skip' in PMS-related"
grep -rnE 'equals\("com\.(htc|hisilicon|dangbei|bestv|softwinner|allwinnertech|mxtech|baidu|google\.android\.katniss)' services/sources framework/sources | sed 's#.*/sources/##' | cut -c1-200
echo "### DevicePolicy / accessibility vendor"
grep -nE "htc|hisi|Prj|hotack|softwinner|whitelist" $S/devicepolicy/DevicePolicyManagerService.java $S/accessibility/AccessibilityManagerService.java | cut -c1-200 | head
echo "### PackageManagerShellCommand hits"
grep -nE "htc|hotack|hisi|Prj|tpjz|keystone|hotel|/oem/|softwinner|allwinner|sunxi|projector" $S/pm/PackageManagerShellCommand.java $S/pm/UserRestrictionsUtils.java $S/pm/ApexManager.java | cut -c1-200 | head
