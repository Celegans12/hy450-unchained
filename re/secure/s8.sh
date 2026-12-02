#!/bin/bash
cd <project>/re/secure
I=../bootloader/work/items
for f in boot_package_scp feb_pkg_scp; do
python3 -I -c "
import sys;d=open(sys.argv[1],'rb').read();d=d[:len(d)//4*4]
open(sys.argv[2],'wb').write(b''.join(d[i:i+4][::-1] for i in range(0,len(d),4)))" $I/$f.bin ${f}_swapped.bin
strings -n 5 ${f}_swapped.bin > strsw_$f.txt
done
diff strsw_boot_package_scp.txt strsw_feb_pkg_scp.txt
r2 -L | grep -i or1k
