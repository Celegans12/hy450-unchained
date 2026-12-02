X=<project>/vendor-fw/hy450-androidpctv/extracted
P=<project>/backup/partitions
T=$(mktemp -d)
echo "== Reserve0: ours (slot a) vs July factory"
for s in ours july; do
  f=$P/Reserve0_a.img; [ $s = july ] && f=$X/Reserve0.fex
  mkdir -p $T/$s; mcopy -n -s -i $f ::/* $T/$s/ 2>/dev/null
done
diff -r $T/ours $T/july && echo "Reserve0 file contents identical" || true
echo "== env: ours vs July factory (variables)"
python3 - $P/env_a.img $X/env.fex <<'PY'
import sys
def kv(p):
    d=open(p,'rb').read()[5:]
    return dict(x.split(b'=',1) for x in d.split(b'\0') if b'=' in x)
a,b=kv(sys.argv[1]),kv(sys.argv[2])
for k in sorted(set(a)|set(b)):
    if a.get(k)!=b.get(k): print(f'  {k.decode():22s} ours={(a.get(k) or b"-")[:50]!r}  july={(b.get(k) or b"-")[:50]!r}')
PY
echo "== bootloader (boot-resource): ours vs July"
for s in ours july; do
  f=$P/bootloader_a.img; [ $s = july ] && f=<project>/vendor-fw/hy450-androidpctv/extracted/boot-resource.fex
  [ -f $f ] || { echo "extracting boot-resource.fex"; PYTHONIOENCODING=utf-8 python3 <project>/device-audit/awimg_list.py "<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img" $X boot-resource.fex >/dev/null; }
  mkdir -p $T/bl_$s; mcopy -n -s -i $f ::/* $T/bl_$s/ 2>/dev/null
done
(cd $T && diff -rq bl_ours bl_july; ls bl_july | head -20)
rm -rf $T
