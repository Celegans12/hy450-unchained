#!/bin/bash
# display.bin / database.TSE / 0x0034 byte-level diff; boot-resource + Reserve0 contents Sep vs Jul.
W=~/fwdl/h713_20250922_gd/work; J=~/ota-work/tree/july/vendor/etc/display/mips; S=$W/tree/vendor_a/etc/display/mips
python3 -I - $J $S <<'PY'
import sys,os
for n in ['database.TSE','display.bin','ProjectID_0x0034.TSE']:
    a=open(os.path.join(sys.argv[1],n),'rb').read(); b=open(os.path.join(sys.argv[2],n),'rb').read()
    d=sum(1 for x,y in zip(a,b) if x!=y)
    r=[];s=None;e=0
    for k,(x,y) in enumerate(zip(a,b)):
        if x!=y:
            if s is None: s=k
            e=k
        elif s is not None and k-e>16: r.append((s,e)); s=None
    if s is not None: r.append((s,e))
    print(n,len(a),len(b),'diff bytes',d,'ranges',len(r),[(hex(x),hex(y)) for x,y in r[:8]])
PY
echo "== display.bin strings diff"; diff <(strings -n 8 $J/display.bin | sort -u) <(strings -n 8 $S/display.bin | sort -u) | grep '^[<>]' | head -30
for d in ex jul; do mkdir -p $W/$d/bres $W/$d/res0
  for p in boot-resource Reserve0; do f=$W/$d/$p.fex; o=$W/$d/$([ $p = Reserve0 ] && echo res0 || echo bres)
    rm -rf $o/*; 7z x -y -o$o $f >/dev/null 2>&1 || mcopy -s -i $f ::/ $o/ 2>/dev/null; echo "== $d $p: $(find $o -type f | wc -l) files"; done
done
for p in bres res0; do echo "######## $p (jul vs sep)"; (cd $W/jul/$p && find . -type f -exec sha256sum {} + | sort -k2) > /tmp/h7a; (cd $W/ex/$p && find . -type f -exec sha256sum {} + | sort -k2) > /tmp/h7b
 join -1 2 -2 2 -a1 -a2 -e MISSING -o 0,1.1,2.1 /tmp/h7a /tmp/h7b | awk '{s=($2==$3)?"same":"DIFF"; print $1, substr($2,1,12), substr($3,1,12), s}'; done
