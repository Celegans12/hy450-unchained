T=~/ota-work/tree; J=~/ota-tools/jadx/bin/jadx; O=~/ota-work/fwres
for s in old new; do
  [ -d $O/$s ] || timeout 900 $J -q --no-src -d $O/$s $T/$s/system/system/framework/framework-res.apk >/dev/null 2>&1
  f=$(find $O/$s -name 'config_webview_packages.xml' | head -1)
  echo "== $s framework-res: ${f#$O/}"; cat "$f" 2>/dev/null | grep -vE '^\s*$|^<\?xml|<!--|-->' | head -20
done
echo "== WebView APKs present"
find $T/new -iname '*webview*.apk' -printf '%P %s bytes\n' 2>/dev/null
for a in $(find $T/new -iname '*webview*.apk'); do
  echo "$(basename $a): $(unzip -p $a AndroidManifest.xml 2>/dev/null | strings -e l | grep -m3 -E 'com\.(android|google)\.(android\.)?webview|^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | tr '\n' ' ')"
done
echo "== overlays touching webview"
grep -rl 'webview' $T/new/product/overlay $T/new/vendor/overlay 2>/dev/null | head
