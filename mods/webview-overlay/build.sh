set -e
D=<project>/mods/webview-overlay
K=<project>/mods/keys
W=$(mktemp -d)
mkdir -p $W/res/xml
SIG=$(base64 -w0 $K/google-webview-cert.der)
cat > $W/res/xml/config_webview_packages.xml <<EOF
<?xml version="1.0" encoding="utf-8"?>
<webviewproviders>
    <!-- Google's Play-updatable WebView. Valid only if signed by this certificate. -->
    <webviewprovider description="Android System WebView (Google)"
        packageName="com.google.android.webview" availableByDefault="true">
        <signature>$SIG</signature>
    </webviewprovider>
    <!-- Stock AOSP WebView (83.0.4103.120), kept as fallback. -->
    <webviewprovider description="Android WebView"
        packageName="com.android.webview" availableByDefault="true">
    </webviewprovider>
</webviewproviders>
EOF
cp $W/res/xml/config_webview_packages.xml $D/config_webview_packages.generated.xml
aapt package -f -M $D/AndroidManifest.xml -S $W/res -I /usr/lib/android-sdk/platforms/android-23/android.jar -F $W/unsigned.apk
zipalign -f 4 $W/unsigned.apk $W/aligned.apk
apksigner sign --key $K/platform.pk8 --cert $K/platform.x509.pem --out $D/HY450-WebViewOverlay.apk $W/aligned.apk
apksigner verify --print-certs $D/HY450-WebViewOverlay.apk | head -3
aapt dump xmltree $D/HY450-WebViewOverlay.apk AndroidManifest.xml | grep -E 'package|overlay|targetPackage'
unzip -l $D/HY450-WebViewOverlay.apk
rm -rf $W
