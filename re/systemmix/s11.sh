L=~/ota-work/tree/july/system/system/lib/libsystemmixservice.so
xxd -s 0x3718 -l 8 $L; xxd -s 0x3878 -l 6 $L
# resolve all thumb "ldr rX,[pc,#imm]" + later "add rX, pc" pairs to strings
python3 - "$L" <project>/re/systemmix/libsystemmixservice.dis.ann <<'EOF'
import sys,re,struct
f=open(sys.argv[1],'rb').read()
lines=open(sys.argv[2]).read().splitlines()
def cstr(a):
    if a<0x33d0 or a>=0x3b90: return None
    e=f.index(b'\0',a); return f[a:e].decode('latin1')
pend={}
func=''
for l in lines:
    m=re.match(r'^([0-9a-f]{8}) <(.*)>:',l)
    if m: func=m.group(2).split('(')[0]; pend={}; continue
    m=re.match(r'\s+([0-9a-f]+):\s+[0-9a-f ]+\s+ldr\s+(r\d+), \[pc, #(\d+)\]',l)
    if m:
        a=int(m.group(1),16); lit=((a+4)&~3)+int(m.group(3))
        pend[m.group(2)]=struct.unpack_from('<I',f,lit-0x1000)[0]; continue
    m=re.match(r'\s+([0-9a-f]+):\s+[0-9a-f ]+\s+add\s+(r\d+), pc',l)
    if m and m.group(2) in pend:
        a=int(m.group(1),16); t=(a+4+pend[m.group(2)])&0xffffffff
        s=cstr(t)
        if s is not None: print(func, hex(a), repr(s))
EOF
