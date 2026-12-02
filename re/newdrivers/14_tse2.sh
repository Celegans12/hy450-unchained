#!/bin/bash
J=~/ota-work/tree/july/vendor/etc/display/mips
python3 -I /tmp/tse.py $J/*.TSE | grep -E 'database|0x0030|0x0012|pq_custom|projecttable'
ls $J; sha256sum $J/display.bin ~/fwdl/hy300pro_h713_apctv/drv/img/bres/mips/display.bin | cut -c1-16
echo "== ProjectID_0x0030 byte diffs"
python3 -I - $J/ProjectID_0x0030.TSE ~/fwdl/hy300pro_h713_apctv/drv/img/bres/mips/ProjectID_0x0030.TSE ~/fwdl/hy350max_20260113/work/tree/vendor_a/etc/display/dp/tse/customer/ProjectID_0x0030.TSE ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/display/dp/tse/customer/ProjectID_0x0030.TSE <<'PY'
import sys
fs=[open(p,'rb').read() for p in sys.argv[1:]]
a=fs[0]
for i,b in enumerate(fs[1:],1):
    n=sum(1 for x,y in zip(a[26:],b[26:]) if x!=y)
    # contiguous ranges
    r=[];s=None
    for k,(x,y) in enumerate(zip(a,b)):
        if x!=y:
            if s is None: s=k
            e=k
        elif s is not None and k-e>16: r.append((s,e)); s=None
    if s is not None: r.append((s,e))
    print(sys.argv[i+1].split('/')[-5:], 'len',len(b),'body bytes differing',n,'ranges',[(hex(x),hex(y)) for x,y in r[:12]], len(r))
PY
echo "== H726 table names vs ours database (first strings)"
strings -n 8 $J/database.TSE | head -5; strings -n 8 ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/display/dp/tse/main/main.TSE | head -5
strings -n 6 $J/ProjectID_0x0030.TSE | head -8 | tr '\n' '|'; echo; strings -n 6 ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/display/dp/tse/customer/ProjectID_0x0030.TSE | head -8 | tr '\n' '|'; echo
echo "== panel_config ours"; P=$(find ~/ota-work/tree/july ~/ota-work/re-display -name 'panel_config.ini' | head -1); echo $P; grep -E 'ProjectID|HTotal|VTotal|PanelDCLK|DualPort' $P
