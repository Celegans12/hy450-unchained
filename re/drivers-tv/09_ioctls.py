#!/usr/bin/env python3
# Extract ioctl cmd constants from objdump -dr output for named functions and decode _IOC
import re,sys,os
D='<project>/re/drivers-tv/dis'
def funcs(path):
    cur=None; out={}
    for l in open(path,errors='replace'):
        m=re.match(r'^([0-9a-f]+) <([^>]+)>:',l)
        if m: cur=m.group(2); out.setdefault(cur,[]); continue
        if cur: out[cur].append(l.rstrip())
    return out
def dec(v):
    d=(v>>30)&3; sz=(v>>16)&0x3fff; t=(v>>8)&0xff; nr=v&0xff
    dn={0:'_IO',1:'_IOW',2:'_IOR',3:'_IOWR'}[d]
    tc=chr(t) if 32<t<127 else hex(t)
    return f"{dn}('{tc}',{nr},{sz})"
def consts(lines):
    regs={}; vals=[]
    for l in lines:
        m=re.search(r'\tmovw\t(\w+), #(\d+)',l)
        if m: regs[m.group(1)]=int(m.group(2)); vals.append(int(m.group(2))); continue
        m=re.search(r'\tmovt\t(\w+), #(\d+)',l)
        if m and m.group(1) in regs: vals.append((int(m.group(2))<<16)|regs[m.group(1)]); continue
        m=re.search(r'\.word\t0x([0-9a-f]+)',l)
        if m: vals.append(int(m.group(1),16)); continue
        m=re.search(r'\t(cmp|sub|subs|add|mov|mvn|movs)\t\w+, (\w+, )?#(\d+)',l)
        if m: vals.append(int(m.group(3)))
    return vals
for mod,fn in [(a.split(':')[0],a.split(':')[1]) for a in sys.argv[1:]]:
    F=funcs(f'{D}/{mod}.dis')
    for name in F:
        if re.fullmatch(fn,name):
            vs=consts(F[name]); seen=[]
            for v in vs:
                d=(v>>30)&3; t=(v>>8)&0xff; sz=(v>>16)&0x3fff
                if v>0xff and ((d and sz and sz<0x1000 and 0x20<t<0x7f) or (d==0 and (v>>16)==0 and 0x20<t<0x7f)):
                    if v not in seen: seen.append(v)
            print(f"== {mod}:{name} ({len(F[name])} lines)")
            for v in seen: print(f"   0x{v:08x} {dec(v)}")
