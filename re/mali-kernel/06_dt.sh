#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
python3 - <<'P'
d=open('mali_kbase.ko','rb').read()
for off in (0x4567,0x456b):
    b=0x3c914+off; print(hex(off), d[b:d.index(b'\0',b)])
P
awk '/gpu@0x01800000|gpu@1800000/{f=1} f{print; if(/^\t\};/) exit}' ~/ota-work/dt/sunxi.dts | head -150
grep -n -i -E 'gpu|mali' ~/ota-work/dt/sunxi.dts | head -40
