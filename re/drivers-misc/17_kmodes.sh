#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
O=<project>/re/drivers-misc
python3 - <<'PY' > $O/17_module_attr_modes.txt
import subprocess,struct,re
M='~/ota-work/vendorlibs/lib/modules/'
for mod in ['stk3x1x','gslX680new']:
    f=M+mod+'.ko'
    # get .data contents
    out=subprocess.run(['arm-linux-gnueabi-objcopy','-O','binary','--only-section=.data',f,'/tmp/d.bin'],capture_output=True)
    d=open('/tmp/d.bin','rb').read()
    nm=subprocess.run(['arm-linux-gnueabi-nm',f],capture_output=True,text=True).stdout
    for l in nm.splitlines():
        p=l.split()
        if len(p)==3 and p[1] in 'dD' and re.search(r'attr',p[2]):
            off=int(p[0],16)
            if off+6<=len(d):
                mode=struct.unpack_from('<H',d,off+4)[0]
                print(mod,p[2],oct(mode))
PY
