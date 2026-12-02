which unzip python3
cd ~/ota-work/tree/july
n=0
find system product vendor \( -name '*.jar' -o -name '*.apk' \) 2>/dev/null > /tmp/sm_list.txt
wc -l /tmp/sm_list.txt
python3 - <<'EOF'
import zipfile,re
pat=re.compile(rb'SystemMix|systemmix|softwinner/AdManager|admanager_jni|ISystemMixService')
for p in open('/tmp/sm_list.txt').read().split():
    try:
        z=zipfile.ZipFile(p)
    except Exception as e:
        print("ERR",p,e); continue
    for n in z.namelist():
        if n.endswith('.dex') or n.endswith('.so') or n.endswith('.xml') or n.endswith('.json') or n.endswith('.properties'):
            d=z.read(n)
            m=set(pat.findall(d))
            if m: print("HIT",p,n,m)
EOF
echo "== odex/vdex/oat"
find system product vendor \( -name '*.odex' -o -name '*.vdex' -o -name '*.art' -o -name '*.oat' \) 2>/dev/null | xargs grep -a -l -E 'SystemMix|softwinner/AdManager' 2>/dev/null
echo "== native refs to service name (beyond libs)"
grep -rl -a 'softwinner.systemmix' system vendor product 2>/dev/null
grep -rl -a 'ISystemMixService' system vendor product 2>/dev/null
