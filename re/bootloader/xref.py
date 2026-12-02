# usage: xref.py <bin> <base> <regex> [ctx_insns]
# finds strings matching regex, literal-pool refs to them, prints containing code region disasm (ARM)
import re, struct, sys, subprocess
fn, base, pat = sys.argv[1], int(sys.argv[2],16), sys.argv[3].encode()
ctx = int(sys.argv[4]) if len(sys.argv)>4 else 40
b = open(fn,'rb').read()
words = {}
for i in range(0, len(b)-3, 4):
    words.setdefault(struct.unpack_from('<I',b,i)[0], []).append(i)
for m in re.finditer(rb'[\x20-\x7e\t\n]{4,}', b):
    s = m.group()
    if not re.search(pat, s): continue
    va = base + m.start()
    refs = words.get(va, [])
    print('STRING %#x %r  litrefs=%s' % (va, s[:100], [hex(base+r) for r in refs]))
    for r in refs[:4]:
        # find ldr pc-relative instructions referencing this literal (ARM: ldr rX,[pc,#imm] -> e59fXimm)
        users=[]
        for j in range(max(0,r-4096), r, 2):
            h = struct.unpack_from('<H',b,j)[0]
            if (h & 0xf800) == 0x4800:
                if ((j+4)&~3) + (h&0xff)*4 == r: users.append(j)
            if h in (0xf8df,0xf85f) and j+4<=len(b):
                h2 = struct.unpack_from('<H',b,j+2)[0]; imm=h2&0xfff
                tgt = ((j+4)&~3) + (imm if h==0xf8df else -imm)
                if tgt == r: users.append(j)
        for u in users:
            print('  used by ldr at %#x' % (base+u))
            s0 = base+u-ctx*4; e0 = base+u+ctx*4
            out = subprocess.run(['arm-linux-gnueabi-objdump','-D','-b','binary','-marm','-Mforce-thumb','--adjust-vma=%#x'%base,
                '--start-address=%#x'%s0,'--stop-address=%#x'%e0, fn],capture_output=True,text=True).stdout
            print('\n'.join(l for l in out.splitlines() if re.match(r'\s*[0-9a-f]+:',l)))
