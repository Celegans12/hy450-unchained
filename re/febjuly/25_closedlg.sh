cd ~/ota-work/tree
O=<project>/re/febjuly/out
for v in old july; do echo "== $v"; aapt dump xmltree $v/product/app/CloseDialog_QZ/CloseDialog_QZ.apk AndroidManifest.xml | grep -E 'sharedUserId|A: android:name\(0x01010003\)' | grep -oE 'sharedUserId[^ ]*|="[^"]+"' | sed 's/"//g;s/=//' | grep -v '^android.permission' | head -50 | tr '\n' ' '; echo; done
mkdir -p ~/ota-work/febjuly/cd; cd ~/ota-work/febjuly/cd; rm -f *.dex; unzip -o -q ~/ota-work/tree/july/product/app/CloseDialog_QZ/CloseDialog_QZ.apk 'classes*.dex'
strings -n6 classes*.dex | grep -iE 'https?://[a-z0-9.-]+|peasun|aispeech|AudioRecord|BluetoothSpeaker' | sort -u | head -30
