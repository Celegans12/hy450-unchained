cd ~/ota-work/tree
O=<project>/re/febjuly/out
{
echo "== backdoor file hashes old vs july"
for f in system/system/bin/wifi system/system/bin/qw system/system/etc/init/qw.rc system/system/etc/init/systemmix.rc system/system/bin/systemmixservice system/system/bin/hotel_server.sh vendor/etc/init/dbgserver.rc vendor/bin/dbgserver; do
  a=$(sha256sum old/$f 2>/dev/null|cut -c1-12); b=$(sha256sum july/$f 2>/dev/null|cut -c1-12); echo "$f old=$a july=$b"; done
ls -l old/system/system/bin/wifi july/system/system/bin/wifi 2>&1
debugfs -R "stat /system/bin/wifi" ~/ota-work/apctv/lp/system_a.img 2>/dev/null | head -3
echo "== APK versions"
for p in system product; do
  for f in $(grep -h '\.apk$' $O/filediff_$p.txt); do
    for v in old july; do
      base=$v/$p; [ -e "$base/$f" ] || { echo "$v $f: absent"; continue; }
      echo "$v $f: $(aapt dump badging $base/$f 2>/dev/null | head -1 | grep -o "name='[^']*'\|versionCode='[^']*'\|versionName='[^']*'" | tr '\n' ' ')"
    done
  done
done
} > $O/versions.txt 2>&1
cat $O/versions.txt
