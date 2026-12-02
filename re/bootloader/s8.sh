cd <project>/re/bootloader
python3 -I annot.py work/items/boot_package_u-boot.bin 4a000000 uboot_july.dis
python3 -I annot.py work/items/feb_pkg_u-boot.bin 4a000000 uboot_feb.dis
wc -l uboot_july.dis
# command table: find struct cmd_tbl entries: name ptr string, maxargs small, repeatable 0/1, func thumb ptr
python3 -I - <<'P' > uboot_july_cmds.txt
import struct,re
b=open('work/items/boot_package_u-boot.bin','rb').read(); base=0x4a000000
def s(va):
    o=va-base
    if 0<=o<len(b):
        m=re.match(rb'[a-z0-9_\-\.]{2,24}\x00',b[o:o+30]); return m.group()[:-1].decode() if m else None
for i in range(0,len(b)-24,4):
    n,mx,rep,fnp,us,hp=struct.unpack_from('<6I',b,i)
    nm=s(n)
    if nm and 0<mx<=64 and rep in (0,1) and base<fnp<base+len(b) and fnp&1:
        print('%#x %-20s maxargs %d rep %d func %#x'%(base+i,nm,mx,rep,fnp&~1))
P
wc -l uboot_july_cmds.txt; cat uboot_july_cmds.txt | awk '{print $2}' | tr '\n' ' '
