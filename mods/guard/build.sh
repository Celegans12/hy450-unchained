set -e
D=<project>/mods/guard
K=<project>/mods/keys
AJ=/usr/lib/android-sdk/platforms/android-23/android.jar
DX=$(command -v dx || command -v dalvik-exchange || ls /usr/lib/android-sdk/build-tools/*/dx 2>/dev/null | head -1)
[ -n "$DX" ] || { echo "dx not found:"; dpkg -L dalvik-exchange | grep -E 'bin|dx' | head; exit 1; }
W=$(mktemp -d)
mkdir -p $W/classes
# Stubs for hidden/system APIs are compiled alongside but removed before dexing (the framework provides them).
javac -source 8 -target 8 -nowarn -bootclasspath $AJ -sourcepath $D/stubs -d $W/classes $(find $D/src -name '*.java') 2>&1 | grep -vE 'warning|^Note' || true
[ -f $W/classes/org/hy450/guard/OtaService.class ] || { echo "javac failed"; exit 1; }
rm -rf $W/classes/android
$DX --dex --output=$W/classes.dex $W/classes
aapt package -f -M $D/AndroidManifest.xml -I $AJ -F $W/unsigned.apk
(cd $W && aapt add unsigned.apk classes.dex >/dev/null)
zipalign -f 4 $W/unsigned.apk $W/aligned.apk
apksigner sign --key $K/platform.pk8 --cert $K/platform.x509.pem --out $D/HY450-Guard.apk $W/aligned.apk
apksigner verify --print-certs $D/HY450-Guard.apk | head -2
aapt dump badging $D/HY450-Guard.apk | grep -E "^package|sharedUser|launchable" || true
unzip -l $D/HY450-Guard.apk
rm -rf $W
