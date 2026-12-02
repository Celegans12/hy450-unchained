cd ~/ota-work/tree
O=<project>/re/febjuly/out; mkdir -p $O
for p in system vendor product; do
  [ -s july.$p.sha ] || (cd july/$p && find . -type f -print0 | sort -z | xargs -0 sha256sum > ../../july.$p.sha)
  [ -s july.$p.links ] || (cd july/$p && find . -type l -printf '%p -> %l\n' | sort > ../../july.$p.links)
  python3 - "$p" > $O/filediff_$p.txt <<'PY'
import sys
p=sys.argv[1]
def load(f):
    d={}
    for l in open(f):
        h,n=l.rstrip('\n').split('  ',1); d[n]=h
    return d
o=load(f'old.{p}.sha'); j=load(f'july.{p}.sha')
add=sorted(set(j)-set(o)); rem=sorted(set(o)-set(j)); ch=sorted(k for k in set(o)&set(j) if o[k]!=j[k])
print(f'# {p}: added {len(add)} removed {len(rem)} changed {len(ch)} same {len(set(o)&set(j))-len(ch)}')
for t,l in (('ADDED',add),('REMOVED',rem),('CHANGED',ch)):
    print(f'## {t}')
    for k in l: print(k)
PY
  diff <(sed 's/^/ /' old.$p.links) <(sed 's/^/ /' july.$p.links) > $O/links_$p.diff
  head -1 $O/filediff_$p.txt; wc -l < $O/links_$p.diff
done
