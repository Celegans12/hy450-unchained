A="<project>/downloads/webview-158.0.8127.93/com.google.android.webview_158.0.8127.93.apk"
echo "== strings in manifest containing the package name"
aapt dump xmltree "$A" AndroidManifest.xml | grep -oE '"[^"]*com\.google\.android\.webview[^"]*"' | sort | uniq -c
echo "== split/static-lib/sharedUser/extractNativeLibs"
aapt dump xmltree "$A" AndroidManifest.xml | grep -iE 'split|static-library|uses-library|sharedUser|extractNativeLibs|isolatedSplits|requiredSplit' | head
echo "== zip entries (libs, arsc) with compression"
python3 - "$A" <<'PY'
import zipfile, sys
z = zipfile.ZipFile(sys.argv[1])
names = z.infolist()
print('entries', len(names))
for i in names:
    if i.filename.startswith(('lib/armeabi-v7a', 'resources.arsc', 'AndroidManifest', 'META-INF')) or i.filename.endswith('.dex') and i.filename.count('/') == 0:
        print(f'{i.filename:60s} {"stored" if i.compress_type == 0 else "deflate"} {i.file_size}')
PY
