#!/bin/bash
# WebView / bundled libwebp versions
IMG=~/ota-work/apctv/lp/system_a.img; O=~/ota-work/julyx/webview; mkdir -p $O
for d in /system/app /system/priv-app /product/app /system/product/app; do debugfs -R "ls $d" $IMG 2>/dev/null | tr -s ' ' '\n' | grep -iE "webview|chrome|browser" | sed "s#^#$d/#"; done
debugfs -R "ls /system/app/webview" $IMG 2>/dev/null
debugfs -R "rdump /system/app/webview $O" $IMG 2>/dev/null
find $O -type f | head
A=$(find $O -name "*.apk" | head -1)
[ -n "$A" ] && unzip -p "$A" AndroidManifest.xml | python3 -c "
import sys,re
d=sys.stdin.buffer.read()
s=[x.decode('utf-16le') for x in re.findall(rb'((?:[\x20-\x7e]\x00){4,})',d)]
print([x for x in s if re.match(r'^\d+\.\d+\.\d+\.\d+',x) or 'webview' in x.lower()][:6])"
# any app shipping its own libwebp / chromium
