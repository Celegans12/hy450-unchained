for d in /data/user/0/com.htc.htcotaupdate /data/user_de/0/com.htc.htcotaupdate /data/user/0/com.softwinner.update; do
  echo "== $d"; ls -la $d 2>&1
  find $d -type f 2>/dev/null | while read f; do echo "--- $f ($(stat -c %s "$f") bytes)"; case "$f" in *.xml|*.json|*.txt) head -c 3000 "$f"; echo;; esac; done
done
echo "== usagestats"
dumpsys usagestats 2>/dev/null | grep -iE 'htcotaupdate|softwinner.update' | tail -5
echo "== URLs in OTA apk"
cd /data/local/tmp && rm -rf otax && mkdir otax && cd otax
unzip -o -q /product/app/HtcOtaUpdate_QZ/HtcOtaUpdate_QZ.apk 'classes*.dex' 2>/dev/null
for f in classes*.dex; do strings "$f"; done | grep -iE 'https?://|\.com|\.cn' | grep -viE 'android\.com|google|schemas|w3\.org|apache' | sort -u | head -30
cd /data/local/tmp && rm -rf otax
