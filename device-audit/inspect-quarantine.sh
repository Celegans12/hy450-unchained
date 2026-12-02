F=<project>/quarantine/dropper-download-1332.apk.bin
cp "$F" /tmp/q.apk
aapt dump badging /tmp/q.apk 2>/dev/null | grep -E "^package|application-label:|uses-permission:|launchable" | head -30
apksigner verify --print-certs /tmp/q.apk 2>/dev/null | grep -E 'DN|SHA-256'
echo "== hosts/urls in dex"
unzip -p /tmp/q.apk 'classes*.dex' 2>/dev/null | strings -n 8 | grep -oE 'https?://[A-Za-z0-9./_-]+' | sort -u | head -20
echo "== native libs"; unzip -l /tmp/q.apk | grep -E '\.so$' | head
rm -f /tmp/q.apk
