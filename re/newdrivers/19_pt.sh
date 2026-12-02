#!/bin/bash
for f in ~/ota-work/tree/july/vendor/etc/firmware/aic8800d80/fw_patch_table_8800d80_u02.bin ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/firmware/aic8800d80/fw_patch_table_8800d80_u02.bin; do echo "== $f"; strings -n 6 $f | grep -E '^AIC' | uniq -c; done
echo "== tags known to our bsp"; strings -n 6 ~/ota-work/vendorlibs/lib/modules/aic8800_bsp.ko | grep -E '^AIC' | sort -u
echo "== tags known to new bsp"; strings -n 6 ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a/lib/modules/aic8800_bsp.ko | grep -E '^AIC' | sort -u
python3 -I - ~/ota-work/tree/july/vendor/etc/firmware/aic8800d80/fw_patch_table_8800d80_u02.bin ~/fwdl/hy450max_mf/work/tree/vendor_a/etc/firmware/aic8800d80/fw_patch_table_8800d80_u02.bin <<'PY'
import sys,struct
for p in sys.argv[1:]:
    d=open(p,'rb').read(); o=16; out=[]
    while o+24<=len(d):
        tag=d[o:o+16].split(b'\0')[0].decode(errors='replace'); typ,ln=struct.unpack_from('<II',d,o+16)
        out.append((tag,typ,ln)); o+=24+ln*8
        if not tag.startswith('AIC'): break
    print(p.split('/')[3], out)
PY
