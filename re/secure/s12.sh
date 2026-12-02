#!/bin/bash
cd <project>/re/secure
python3 -I - <<'P'
a=open('boot_package_scp_swapped.bin','rb').read(); b=open('feb_pkg_scp_swapped.bin','rb').read()
d=[i for i in range(len(a)) if a[i]!=b[i]]
print('diff bytes',len(d),'first 0x%x last 0x%x'%(d[0],d[-1]))
import collections
c=collections.Counter(i//0x1000 for i in d); print(sorted((hex(k*0x1000),v) for k,v in c.items()))
print('last nonzero july 0x%x feb 0x%x'%(len(a.rstrip(b'\0')),len(b.rstrip(b'\0'))))
P
grep -c lsm6dsv ~/ota-work/dt/pkg_dtb0.dts ~/ota-work/dt/pkg_dtb1.dts
