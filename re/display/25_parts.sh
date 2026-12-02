#!/bin/bash
export MTOOLS_SKIP_CHECK=1
P=<project>/backup/partitions
for n in private frp media_data metadata misc empty Reserve0_b; do
 f=$P/$n.img; echo "===== $n $(stat -c %s $f)"
 file -s $f | cut -c1-200
 python3 -I - "$f" <<'PY'
import sys
d=open(sys.argv[1],'rb').read()
nz=len(d)-d.count(0); ff=d.count(0xff)
# nonzero extents (64K granularity)
ext=[i for i in range(0,len(d),65536) if any(d[i:i+65536])]
print('nonzero bytes',nz,'0xff bytes',ff,'nonzero 64K blocks',len(ext), [hex(x) for x in ext[:10]])
PY
 blkid -p $f 2>/dev/null
 strings -n 6 $f | head -8
done
echo ==== private mdir; mdir -/ -i $P/private.img ::/ 2>&1 | head -30
echo ==== media_data; debugfs -R 'ls -l /' $P/media_data.img 2>&1 | head -30
echo ==== metadata; debugfs -R 'ls -l /' $P/metadata.img 2>&1 | head; debugfs -R 'ls -l /vold' $P/metadata.img 2>&1 | head; debugfs -R 'ls -l /ota' $P/metadata.img 2>&1|head
echo ==== misc; xxd $P/misc.img | grep -v '0000 0000 0000 0000 0000 0000 0000 0000' | head -20
echo ==== frp; xxd $P/frp.img | grep -v '0000 0000 0000 0000 0000 0000 0000 0000' | head -8; xxd -s -16 $P/frp.img
