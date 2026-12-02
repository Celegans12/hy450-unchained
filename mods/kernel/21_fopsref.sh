. <project>/mods/kernel/env.sh
B=~/ota-work/fanmod/vb/x/lib/modules
for m in sunxi-ve:0xe0 google-ve:0x0; do
  f=$B/${m%%:*}.ko; want=${m##*:}
  echo "== $f fops at .rodata+$want"
  # every literal relocated against .rodata whose in-place addend equals the fops offset
  python3 - $f $want <<'PY'
import sys,subprocess,struct,re
f,want=sys.argv[1],int(sys.argv[2],16)
data=open(f,'rb').read()
secs={}
for l in subprocess.run(['readelf','-SW',f],capture_output=True,text=True).stdout.splitlines():
    m=re.match(r'\s*\[\s*(\d+)\]\s+(\S+)\s+\S+\s+[0-9a-f]+\s+([0-9a-f]+)\s+([0-9a-f]+)',l)
    if m: secs[m.group(2)]=(int(m.group(3),16),int(m.group(4),16))
cur=None
for l in subprocess.run(['readelf','-rW',f],capture_output=True,text=True).stdout.splitlines():
    m=re.match(r"Relocation section '\.rel(\S+)'",l)
    if m: cur=m.group(1); continue
    p=l.split()
    if cur and len(p)>=5 and p[2] in ('R_ARM_ABS32','R_ARM_MOVW_ABS_NC','R_ARM_MOVT_ABS') and p[4]=='.rodata':
        off=int(p[0],16); so=secs[cur][0]
        add=struct.unpack('<I',data[so+off:so+off+4])[0] if p[2]=='R_ARM_ABS32' else None
        if add==want: print('ref from',cur,hex(off))
PY
done
