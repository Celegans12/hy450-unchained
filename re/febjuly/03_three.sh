cd ~/ota-work/tree
O=<project>/re/febjuly/out
for p in system vendor product; do
python3 - $p <<'PY'
import sys
p=sys.argv[1]
def load(f):
    d={}
    for l in open(f):
        h,n=l.rstrip('\n').split('  ',1); d[n]=h
    return d
o=load(f'old.{p}.sha'); m=load(f'new.{p}.sha'); j=load(f'july.{p}.sha')
keys=sorted(set(o)|set(m)|set(j))
cnt={}
out=[]
for k in keys:
    a,b,c=o.get(k),m.get(k),j.get(k)
    if a==c and a==b: continue
    if a==c: cls='JULY=FEB (May differed)'
    elif b==c: cls='JULY=MAY'
    elif a==b: cls='NEW IN JULY (May=Feb)'
    else: cls='ALL3 DIFFER'
    cnt[cls]=cnt.get(cls,0)+1
    if k.endswith(('.odex','.vdex','.art','.oat','.prof','.bprof')): continue
    out.append(f'{cls:26s} {k}')
open(f'<project>/re/febjuly/out/three_{p}.txt','w').write('\n'.join(out)+'\n')
print(p,cnt)
PY
done
