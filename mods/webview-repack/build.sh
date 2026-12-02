set -e
D=<project>/mods/webview-repack
K=<project>/mods/keys
A="<project>/downloads/webview-158.0.8127.93/com.google.android.webview_158.0.8127.93.apk"
B="https://android.googlesource.com/platform/build/+/refs/heads/android11-release/target/product/security"
for f in testkey.pk8 testkey.x509.pem; do [ -s $K/$f ] || curl -fsSL "$B/$f?format=TEXT" | base64 -d > $K/$f; done
echo "testkey: $(openssl x509 -in $K/testkey.x509.pem -noout -fingerprint -sha256 | cut -d= -f2)"
W=~/ota-work/wvrepack; mkdir -p $W
python3 $D/repack.py "$A" $W/unsigned.apk com.google.android.webview com.android.webview
zipalign -p -f 4 $W/unsigned.apk $W/aligned.apk
zipalign -c -p 4 $W/aligned.apk && echo "alignment OK"
apksigner sign --key $K/testkey.pk8 --cert $K/testkey.x509.pem --out $W/webview-158.0.8127.93-aosp.apk $W/aligned.apk
apksigner verify --print-certs $W/webview-158.0.8127.93-aosp.apk | grep -E 'SHA-256'
aapt dump badging $W/webview-158.0.8127.93-aosp.apk 2>/dev/null | grep -E "^package:|sdkVersion|native-code" | sed 's/ compileSdk.*//'
aapt dump xmltree $W/webview-158.0.8127.93-aosp.apk AndroidManifest.xml | grep -c 'com.google.android.webview' || true
cp $W/webview-158.0.8127.93-aosp.apk <project>/mods/webview-repack/
ls -l <project>/mods/webview-repack/*.apk
