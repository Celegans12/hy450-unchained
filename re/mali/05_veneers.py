import re
L=open('<project>/re/mali/libGLES_mali.dis').read().splitlines()
W={}
for l in L:
    m=re.match(r'\s+([0-9a-f]+):\s+([0-9a-f]{8})\s',l)
    if m: W[int(m.group(1),16)]=int(m.group(2),16)
plt={int(a,16):n for a,n in (x.split() for x in open('<project>/re/mali/plt_map.txt'))}
def t32(hw1,hw2):
    imm4=hw1&0xf; i=(hw1>>10)&1; imm3=(hw2>>12)&7; imm8=hw2&0xff
    return (imm4<<12)|(i<<11)|(imm3<<8)|imm8
ven={}
for a,w in W.items():
    if a<0xb93000: continue
    # stored as little-endian 32-bit word: low half = first hw
    hw1=w&0xffff; hw2=w>>16
    if (hw1&0xfbf0)==0xf240 and ((hw2>>8)&0xf)==0xc:
        w2=W.get(a+4); w3=W.get(a+8)
        if w2 is None or w3 is None: continue
        lo=t32(hw1,hw2); hi=t32(w2&0xffff,w2>>16)
        if (w3&0xffff)==0x44fc:
            tgt=(a+8+4+((hi<<16)|lo))&0xffffffff
            ven[a]=plt.get(tgt,hex(tgt))
for a,n in sorted(ven.items()):
    if n in('ioctl','getenv','open','__open_2','dlopen','dlsym','fopen','access','stat','mmap','mmap64'): print('%x -> %s'%(a,n))
open('<project>/re/mali/veneers.txt','w').write('\n'.join('%x %s'%(a,n) for a,n in sorted(ven.items())))
