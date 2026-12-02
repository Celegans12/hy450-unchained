#!/bin/bash
# TSE header compare: ours (July boot-resource) vs H713 May vs H726 (vendor/etc/display/dp/tse).
find ~/ota-work -iname 'ProjectID_0x0030.TSE' 2>/dev/null | head; find ~/ota-work -iname 'display.bin' | head -3
OURS=$(dirname $(find ~/ota-work -iname 'ProjectID_0x0030.TSE' | head -1))
cat > /tmp/tse.py <<'PY'
import sys,struct,os,time,binascii,hashlib
for p in sys.argv[1:]:
    d=open(p,'rb').read()
    if d[:3]!=b'TSE': print(f'{p}: not TSE {d[:4]}'); continue
    t=d[3]; hl=d[4]
    # try fields after
    rest=d[5:26]
    ver,ts,pid=struct.unpack_from('<III',d,6)
    print(f'{os.path.basename(p):26s} sz={len(d):7d} sha={hashlib.sha256(d).hexdigest()[:10]} type={t} hdr={hl:#x} hexhdr={d[:26].hex()} ts={time.strftime("%Y-%m-%d",time.gmtime(ts)) if 1.4e9<ts<2e9 else ts}')
PY
for D in $OURS ~/fwdl/hy300pro_h713_apctv/drv/img/bres/mips ~/fwdl/hy350max_20260113/work/tree/vendor_a/etc/display/dp/tse/main ~/fwdl/hy350max_20260113/work/tree/vendor_a/etc/display/dp/tse/customer ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/display/dp/tse/main ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/display/dp/tse/customer; do
  echo "== ${D#$HOME/}"; python3 -I /tmp/tse.py $D/*.TSE | grep -E 'database|0x0030|0x0012|pq_custom|projecttable|main|attribute|table'
done
echo "== display.bin ours vs H713May"; sha256sum $OURS/display.bin ~/fwdl/hy300pro_h713_apctv/drv/img/bres/mips/display.bin | cut -c1-16
echo "== tvpq.db/pq ini hashes"; for t in ~/ota-work/tree/july/vendor ~/fwdl/hy300pro_h713_apctv/drv/tree/vendor_a ~/fwdl/hy350max_20260113/work/tree/vendor_a ~/fwdl/hy450max_mf/work/tree/vendor_a; do echo "-- ${t#$HOME/}"; (cd $t/etc/tvconfig && sha256sum * 2>/dev/null | cut -c1-10,64- ); done
echo "== libtvpq strings ver"; for f in ~/ota-work/tree/july/vendor/lib/libtvpq.so ~/fwdl/hy450max_mf/work/tree/vendor_a/lib/libtvpq.so; do strings -n 6 $f | grep -iE 'version|v[0-9]+\.[0-9]+|20[12][0-9]' | head -5 | tr '\n' '|'; echo; done
echo "== H726 panel_config diff vs ours"; diff <(tr -d '\r' < $OURS/../panel_config.ini 2>/dev/null || true) <(tr -d '\r' < ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/tvconfig/panel_config/panel_config.ini) | head -40
grep -iE 'ProjectID|LVDS|Htotal|Vtotal|DCLK|Width|Height|Interface' ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/tvconfig/panel_config/panel_config.ini | head -20
