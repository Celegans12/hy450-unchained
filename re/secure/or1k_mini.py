# Minimal OpenRISC (or1k) decoder: find code that references given strings and show nearby compares/calls
import sys,struct
d=open(sys.argv[1],'rb').read()   # original big-endian image
W=lambda o: struct.unpack('>I',d[o:o+4])[0]
def s16(x): return x-0x10000 if x&0x8000 else x
names={0x00:'l.j',0x01:'l.jal',0x03:'l.bnf',0x04:'l.bf',0x06:'l.movhi',0x11:'l.jr',0x12:'l.jalr',0x21:'l.lwz',0x24:'l.lbz',0x27:'l.addi',0x29:'l.andi',0x2a:'l.ori',0x35:'l.sw',0x36:'l.sb',0x2f:'l.sfXi',0x39:'l.sfXX',0x38:'alu'}
cc={0:'eq',1:'ne',2:'gtu',3:'geu',4:'ltu',5:'leu',0xa:'gts',0xb:'ges',0xc:'lts',0xd:'les'}
def dis(o):
    w=W(o); op=w>>26; rd=(w>>21)&31; ra=(w>>16)&31; rb=(w>>11)&31; imm=w&0xffff
    n=names.get(op,'op%02x'%op)
    if op in (0,1,3,4): t=w&0x3ffffff; t=t-(1<<26) if t&(1<<25) else t; return '%s 0x%x'%(n,o+4*t)
    if op==0x06: return 'l.movhi r%d,0x%x'%(rd,imm)
    if op==0x2f: return 'l.sf%si r%d,%d'%(cc.get(rd,'?'),ra,s16(imm))
    if op==0x39: return 'l.sf%s r%d,r%d'%(cc.get(rd,'?'),ra,rb)
    if op in (0x27,0x2a,0x29,0x21,0x24): return '%s r%d,r%d,0x%x'%(n,rd,ra,imm)
    if op in (0x35,0x36): return '%s [r%d+%d],r%d'%(n,ra,s16(((w>>10)&0xf800)|(w&0x7ff)),rb)
    return '%s %08x'%(n,w)
for s in sys.argv[2:]:
    so=d.find(s.encode()+b'\0')
    print('== string %r at 0x%x'%(s,so))
    for o in range(0,len(d)-4,4):
        w=W(o)
        if (w>>26) in (0x2a,0x27) and (w&0xffff)==(so&0xffff):
            # look back for movhi with hi part
            ok=any((W(p)>>26)==6 and (W(p)&0xffff)==(so>>16) for p in range(max(0,o-40),o,4))
            if not ok: continue
            print('  ref at 0x%x'%o)
            for p in range(o-120,o+160,4): print('   %05x: %s'%(p,dis(p)))
