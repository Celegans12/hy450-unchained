#!/bin/bash
# File-level diff Sep (h713 20250922) vs our July tree (~/ota-work/tree/july), plus identity props.
set -u
O=<project>/re/h713sep/out; W=~/fwdl/h713_20250922_gd/work; J=~/ota-work/tree
cd $W
for p in system vendor product; do
  [ -s sep.$p.sha ] || (cd tree/${p}_a && find . -type f -print0 | sort -z | xargs -0 sha256sum > ../../sep.$p.sha)
  python3 -I - $J/july.$p.sha sep.$p.sha > $O/02_filediff_$p.txt <<'PY'
import sys
def load(f):
    d={}
    for l in open(f):
        h,n=l.rstrip('\n').split('  ',1); d[n]=h
    return d
o=load(sys.argv[1]); j=load(sys.argv[2])
add=sorted(set(j)-set(o)); rem=sorted(set(o)-set(j)); ch=sorted(k for k in set(o)&set(j) if o[k]!=j[k])
print(f'# added {len(add)} removed {len(rem)} changed {len(ch)} same {len(set(o)&set(j))-len(ch)}')
for t,l in (('ADDED',add),('REMOVED',rem),('CHANGED',ch)):
    print(f'## {t}')
    for k in l: print(k)
PY
  echo "$p: $(head -1 $O/02_filediff_$p.txt)"
done
echo "== identity props"
for t in "$J/july" "$W/tree"; do echo "-- $t"
 for f in $t/system*/system/build.prop $t/vendor*/build.prop $t/product*/etc/build.prop $t/vendor*/default.prop; do [ -f $f ] || continue
  grep -hE 'ro\.(build\.(fingerprint|display\.id|version\.(incremental|security_patch|release)|date=|flavor|product)|product\.(board|device|name|model|brand|manufacturer)|board\.platform|vendor\.build\.(fingerprint|security_patch)|sys\.channel|.*channel)|hy\.|deviceName|storeos|board' $f | sed "s#^#$(basename $(dirname $f))/$(basename $f): #"; done | sort -u
done
