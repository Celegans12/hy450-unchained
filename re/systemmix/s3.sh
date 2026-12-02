cat <project>/device-audit/research-20261202/getenforce.txt
grep -n -i -E 'systemmix|softwinner' <project>/device-audit/research-20261202/service-list.txt
V=~/ota-work/tree/july/vendor/etc/selinux/vendor_sepolicy.cil
grep -n 'softwinner_service' $V | grep -v typeattributeset | head -40
grep -n -E '^\(allow (untrusted_app|appdomain|platform_app|system_app|priv_app)[^ ]* (softwinner_service|systemmix)' $V
echo "== jadx refs"
for d in ~/ota-work/julyx/fwjadx ~/ota-work/vapps/jadx; do
  grep -rl -E 'SystemMix|softwinner\.systemmix|AdManager|systemmix' $d 2>/dev/null | head -60
done
echo "== where class lives"
cd ~/ota-work/tree/july
for f in $(find system product vendor -name '*.jar' -o -name '*.apk' 2>/dev/null); do
  if unzip -p "$f" '*.dex' 2>/dev/null | grep -a -q -E 'com/softwinner/SystemMix|softwinner/AdManager|systemmix'; then echo "HIT $f"; fi
done
find system product vendor -name '*.odex' -o -name '*.vdex' 2>/dev/null | while read f; do grep -a -l -q -E 'com/softwinner/SystemMix|softwinner/AdManager' "$f" && echo "HITODEX $f"; done
