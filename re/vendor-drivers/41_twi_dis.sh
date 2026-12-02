#!/bin/bash
# Disassembly checks + data lookups for twi-sunxi reconstruction.
R=<project>/re/vendor-drivers
V=~/ota-work/apctv/vmx/vmlinux
. <project>/mods/kernel/env.sh >/dev/null 2>&1
OD=${CROSS_COMPILE}objdump
echo "=== handler tail (xfer_complete)"
$OD -d --start-address=0xc06f5d38 --stop-address=0xc06f5da8 $V | tail -n +7
echo "=== status_show"
$OD -d --start-address=0xc06f4920 --stop-address=0xc06f4adc $V | tail -n +7 | head -80
python3 -I - "$V" <<'EOF'
import struct,sys
d=open(sys.argv[1],'rb').read()
sh,=struct.unpack_from('<I',d,0x20); es,n=struct.unpack_from('<HH',d,0x2e)
secs=[struct.unpack_from('<10I',d,sh+i*es) for i in range(n)]
shstr=secs[struct.unpack_from('<H',d,0x32)[0]]
def nm(s): o=shstr[4]+s[0]; return d[o:d.index(b'\0',o)].decode()
def off(a):
    for s in secs:
        if s[3] and s[1]!=8 and s[3]<=a<s[3]+s[5]: return s[4]+a-s[3]
def rs(a,n=400):
    o=off(a); return d[o:o+n].split(b'\0')[0]
def u32(a): return struct.unpack_from('<I',d,off(a))[0]
print("twi_status table:")
for i in range(6):
    p=u32(0xc0ebe130+4*i); print(i,hex(p),rs(p) if off(p) else None)
# find kernel_param pointing to __param_str_debug c0ebe41b
for s in secs:
    if nm(s)=='__param':
        b=d[s[4]:s[4]+s[5]]
        for i in range(0,len(b),4):
            if struct.unpack_from('<I',b,i)[0]==0xc0ebe41b:
                f=struct.unpack_from('<IIIHbbI',b,i)
                print("__param entry @",hex(s[3]+i),"name,mod,ops,perm,level,flags,arg=",[hex(x) for x in f])
EOF
echo "=== status_show literal pool strings"
$OD -d --start-address=0xc06f4920 --stop-address=0xc06f4adc $V | grep -oE "\.word\s+0x[0-9a-f]+" | awk '{print $2}' | while read w; do python3 -I - "$V" "$w" <<'EOF'
import struct,sys
d=open(sys.argv[1],'rb').read(); a=int(sys.argv[2],16)
sh,=struct.unpack_from('<I',d,0x20); es,n=struct.unpack_from('<HH',d,0x2e)
for i in range(n):
    s=struct.unpack_from('<10I',d,sh+i*es)
    if s[3] and s[1]!=8 and s[3]<=a<s[3]+s[5]:
        o=s[4]+a-s[3]; print(hex(a), d[o:o+500].split(b'\0')[0]); break
EOF
done
echo "=== ptype of inlined helpers"
gdb -q -batch -nx -ex "set width 0" -ex "info scope twi_drv_enable_tran_irq" -ex "info scope twi_drv_disable_dma_irq" -ex "info scope twi_drv_disable_tran_irq" -ex "info scope twi_soft_reset" $V 2>&1 | head -30
nm $V | grep -E "param_ops_int$|param_ops_uint$"
grep -E " (dump_reg)$" /tmp/nm_all.txt; grep -n "dump_reg" ~/ota-work/apctv/vmx/Module.symvers 2>/dev/null | head -2
