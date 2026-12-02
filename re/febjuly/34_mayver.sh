cd ~/ota-work/tree
for f in tpjz_allwinner HanYingH713TVApp_HY AirPlayServer StoreOs_QZ CloseDialog_QZ HTC_Wizard_QZ HiFileManager iOSUsbCastServer htc_cast HYK_TEST; do
 echo "$f May: $(aapt dump badging new/product/app/$f/$f.apk 2>/dev/null | head -1 | grep -o "versionName='[^']*'")"
done
echo "SpectraOS May: $(aapt dump badging new/product/app/SpectraOS/SpectraOS.apk | head -1 | grep -o "versionName='[^']*'")"
echo "NFX May: $(aapt dump badging new/system/system/app/NFXAccessibility/NFXAccessibility.apk | head -1 | grep -o "versionName='[^']*'")"
