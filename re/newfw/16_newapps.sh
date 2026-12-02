#!/bin/bash
# Manifest + key-string summary of new/changed vendor apps in Jan-2026 (and July StoreOS for reference).
J=$HOME/fwdl/hy350max_20260113/work/tree; L=$HOME/ota-work/tree/july; T=$(mktemp -d)
for a in $J/product_a/app/YTAccessibility/YTAccessibility.apk $J/system_a/system/app/ScreenCast_QZ_Feitu/ScreenCast_QZ_Feitu.apk $J/product_a/app/HYK_TEST_PCBA/HYK_TEST_PCBA.apk $J/product_a/app/StoreOs_QZ/StoreOs_QZ.apk $J/product_a/app/CloseDialog/CloseDialog.apk $J/product_a/app/MagcubicOS/MagcubicOS.apk $(find $J -name 'HTC_Music*.apk') $J/product_a/app/HtcOtaUpdate_QZ/HtcOtaUpdate_QZ.apk; do
  n=$(basename $a .apk); echo "######## $n ($(aapt dump badging $a 2>/dev/null | head -1 | grep -o "name='[^']*'" | head -1))"
  aapt dump permissions $a 2>/dev/null | grep -oE "name='[^']*'" | cut -d\' -f2 | grep -vE 'INTERNET|ACCESS_NETWORK|WAKE_LOCK|VIBRATE' | tr '\n' ' '; echo
  aapt dump xmltree $a AndroidManifest.xml 2>/dev/null | grep -E 'BIND_ACCESSIBILITY|accessibilityservice|BOOT_COMPLETED|android:exported\(0x[0-9a-f]+\)=\(type 0x12\)0xffffffff' | sort | uniq -c | head
  rm -rf $T/x; mkdir $T/x; unzip -q -o $a 'classes*.dex' -d $T/x
  strings -n 5 $T/x/*.dex | grep -oE 'silentInstall|silentUninstall|pm install|bootStartup|launchType|installPackage|deletePackage|com\.mm\.droid[a-z.]*|com\.tvhub[a-z.]*|sys\.ytb\.start|chanKey|ChannelKey|/sign/app/[a-z/]+|/channel/check|deepseek|sk-[A-Za-z0-9]{8}|hotack[a-z._]*|writesn|silentsdk|MacAddress|ro\.serialno|ip_country_code' | sort | uniq -c | head -30
done
rm -rf $T
