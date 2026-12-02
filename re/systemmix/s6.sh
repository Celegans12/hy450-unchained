cd ~/ota-work/tree/july
ls; ls system/system | head -40
python3 - <<'EOF'
import zipfile,re
c=0;d_=0
for p in open('/tmp/sm_list.txt').read().split():
    try: z=zipfile.ZipFile(p)
    except: continue
    for n in z.namelist():
        if n.endswith('.dex'):
            d_+=1
            if b'com/softwinner/Gpio' in z.read(n): print("sanity",p)
print("dexcount",d_)
EOF
find system product vendor -name '*.odex' | wc -l
ls ~/ota-work/tree/ ; ls ~/ota-work
grep -rl -a -E 'systemmix|SystemMix' ~/ota-work/tree/july/oem 2>/dev/null
grep -i -E 'systemmix' <project>/device-audit/*.txt 2>/dev/null | head
