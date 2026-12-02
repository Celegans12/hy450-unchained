import sys,struct,subprocess
vm=sys.argv[1]; ko=sys.argv[2]; d=open(vm,'rb').read()
syms={}
for l in subprocess.run(['nm',vm],capture_output=True,text=True).stdout.splitlines():
    p=l.split()
    if len(p)==3 and not p[2].startswith('$'): syms.setdefault(int(p[0],16),p[2])
va0,off0=0xc1400000,0x12f0000
for a in range(0xc1465ed8-48,0xc1465ed8+40,4):
    w,=struct.unpack('<I',d[off0+a-va0:off0+a-va0+4])
    print(hex(a),hex(a-0xc1465ed8),hex(w),syms.get(w,''),'<- ioctl slot' if a==0xc1465ed8 else '')
# literal used by our module for the memremap fops base
dis=subprocess.run(['bash','-c',f'. <project>/mods/kernel/env.sh; $CROSS_COMPILE''objdump -d {ko}'],capture_output=True,text=True).stdout
import re
print(sorted(set(re.findall(r'\.word\s+0xc146[0-9a-f]{4}',dis))))
