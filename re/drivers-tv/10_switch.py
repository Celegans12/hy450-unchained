#!/usr/bin/env python3
# Resolve compare-tree ioctl dispatch: track constants in regs, record cmp <cmdreg>,X ; beq target
# then for each target print the first few calls (bl) and copy sizes as a handler hint.
import re,sys
D='<project>/re/drivers-tv/dis'
def dec(v):
    d=(v>>30)&3; sz=(v>>16)&0x3fff; t=(v>>8)&0xff; nr=v&0xff
    dn={0:'_IO',1:'_IOW',2:'_IOR',3:'_IOWR'}[d]
    tc=chr(t) if 32<t<127 else hex(t)
    return f"{dn}('{tc}',{nr},{sz})"
def run(mod,fn,cmdreg='r1',nhint=4):
    lines=[]; cur=None
    for l in open(f'{D}/{mod}.dis',errors='replace'):
        m=re.match(r'^([0-9a-f]+) <([^>]+)>:',l)
        if m: cur=m.group(2); continue
        if cur==fn: lines.append(l.rstrip())
    ins=[]; words={}
    for l in lines:
        m=re.match(r'\s+([0-9a-f]+):\t(\S+)\t?(.*)',l)
        if m:
            a=int(m.group(1),16); op=m.group(2); args=m.group(3)
            ins.append((a,op,args))
            if op=='.word': words[a]=int(args.split()[0],16)
        else:
            m2=re.match(r'\s+([0-9a-f]+): R_ARM_CALL\s+(\S+)',l)
            if m2 and ins: ins[-1]=ins[-1]+(m2.group(2),)
    regs={}; res=[]; pend=None
    for i,t in enumerate(ins):
        a,op,args=t[:3]
        m=re.match(r'(r\d+|ip|lr), \[pc, #(-?\d+)\]\s+@ ([0-9a-f]+)',args)
        if op=='ldr' and m:
            regs[m.group(1)]=words.get(int(m.group(3),16)); continue
        m=re.match(r'(r\d+|ip), #(\d+)',args)
        if op=='movw' and m: regs[m.group(1)]=int(m.group(2)); continue
        if op=='movt' and m and regs.get(m.group(1)) is not None: regs[m.group(1)]=(int(m.group(2))<<16)|(regs[m.group(1)]&0xffff); continue
        if op=='mov' and m: regs[m.group(1)]=int(m.group(2)); continue
        m=re.match(r'(r\d+|ip), (r\d+|ip), #(-?\d+)',args)
        if op in('sub','add') and m and regs.get(m.group(2)) is not None:
            v=int(m.group(3)); v = -v if op=='sub' else v
            regs[m.group(1)]=(regs[m.group(2)]+v)&0xffffffff; continue
        m=re.match(rf'{cmdreg}, (r\d+|ip)$',args)
        if op=='cmp' and m: pend=regs.get(m.group(1)); continue
        m=re.match(rf'{cmdreg}, #(\d+)',args)
        if op=='cmp' and m: pend=int(m.group(1)); continue
        if op=='beq' and pend is not None:
            res.append((pend,int(args.split()[0],16)))
        if op not in ('beq','bhi','bcs','bls','bcc','bne','bgt','blt'): pend = pend if op.startswith('b') and False else (None if op=='cmp' else pend)
    byaddr={t[0]:k for k,t in enumerate(ins)}
    print(f"== {mod}:{fn}")
    for v,tgt in sorted(set(res)):
        k=byaddr.get(tgt); hint=[]
        if k is not None:
            for t in ins[k:k+60]:
                if len(t)>3 and t[3] not in('__gnu_mcount_nc','__check_object_size'): hint.append(t[3])
                if t[1]=='mov' and t[2].startswith('r2, #') and len(hint)<1: hint.append('sz'+t[2][4:])
                if len(hint)>=nhint: break
        print(f"   0x{v:08x} {dec(v):22s} -> {tgt:x} {' '.join(hint)}")
if __name__=='__main__':
    for a in sys.argv[1:]:
        p=a.split(':'); run(p[0],p[1],p[2] if len(p)>2 else 'r1')
