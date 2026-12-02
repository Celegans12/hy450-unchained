# annotate full Thumb disassembly of a U-Boot image: literal loads -> value + string
import re, struct, sys, subprocess
fn, base, out = sys.argv[1], int(sys.argv[2],16), sys.argv[3]
b = open(fn,'rb').read()
def sat(va):
    o = va-base
    if 0<=o<len(b):
        m = re.match(rb'[\x20-\x7e\t\n]{3,}', b[o:o+120])
        if m and (o==0 or b[o-1]==0 or True): return m.group().decode()
    return None
dis = subprocess.run(['arm-linux-gnueabi-objdump','-D','-b','binary','-marm','-Mforce-thumb','--adjust-vma=%#x'%base, fn],capture_output=True,text=True).stdout
rx = re.compile(r'@ \((0x[0-9a-f]+)\)')
with open(out,'w') as o:
    for l in dis.splitlines():
        m = rx.search(l)
        if m and 'ldr' in l:
            a = int(m.group(1),16)-base
            if 0<=a<=len(b)-4:
                v = struct.unpack_from('<I',b,a)[0]
                s = sat(v)
                l += '  ; =%#x' % v + (' "%s"' % s.replace('\n','\n') if s else '')
        o.write(l+'\n')
