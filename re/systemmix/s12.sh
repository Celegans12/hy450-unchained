cd ~/ota-work/tree/july
echo "== init.svc.systemmix / ctl refs"; grep -rl -a -E 'svc\.systemmix|start systemmix|systemmix' --include='*.rc' system vendor product 2>/dev/null
grep -rl -a 'init.svc.systemmix' system vendor product 2>/dev/null
echo "== mediasw.stopscaner"; grep -rl -a 'mediasw.stopscaner' system vendor product 2>/dev/null
echo "== advert.bmp / Reserve0 users"; grep -rl -a -E 'advert\.bmp|/Reserve0' system vendor product 2>/dev/null | head -20
python3 - <<'EOF'
import zipfile,re
pat=re.compile(rb'advert\.bmp|Reserve0|mediasw\.stopscaner|bootanimation\.zip')
for p in open('/tmp/sm_list.txt').read().split():
    try: z=zipfile.ZipFile('~/ota-work/tree/july/'+p)
    except Exception as e: continue
    for n in z.namelist():
        if n.endswith('.dex'):
            m=set(pat.findall(z.read(n)))
            if m: print("HIT",p,n,m)
EOF
echo "== fstab Reserve0"; grep -h -i reserve0 vendor/etc/fstab* system/system/etc/init/*.rc vendor/etc/init/*.rc 2>/dev/null | head
