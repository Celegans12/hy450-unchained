import re,sys
O='<project>/re/mali/'
lines=open(O+'libGLES_mali.dis').read().splitlines()
sites=[i for i,l in enumerate(lines) if re.search(r'\sblx?\s+b94760\b',l)]
out=open(O+'ioctl_sites.txt','w')
for i in sites:
    out.write('='*60+'\n')
    for l in lines[max(0,i-30):i+3]: out.write(l+'\n')
    # resolve r1
    lo=hi=None; regs={}
    for l in lines[max(0,i-60):i]:
        m=re.search(r'\tmovw\s+(r\d+), #(\d+)',l)
        if m: regs[m.group(1)]=int(m.group(2)); continue
        m=re.search(r'\tmovt\s+(r\d+), #(\d+)',l)
        if m and m.group(1) in regs: regs[m.group(1)]|=int(m.group(2))<<16; continue
        m=re.search(r'\tmovs?\.?w?\s+(r\d+), (r\d+)$',l)
        if m and m.group(2) in regs: regs[m.group(1)]=regs[m.group(2)]; continue
        m=re.search(r'\tldr\.?w?\s+(r\d+), \[pc.*@ \(([0-9a-f]+)',l)
        if m: regs[m.group(1)]=('lit',m.group(2))
    r1=regs.get('r1')
    addr=lines[i].split(':')[0].strip()
    if isinstance(r1,int):
        d=r1>>30; sz=(r1>>16)&0x3fff; ty=(r1>>8)&0xff; nr=r1&0xff
        s='%s r1=0x%08x dir=%d size=%d type=0x%x nr=%d'%(addr,r1,d,sz,ty,nr)
    else: s='%s r1=%s'%(addr,r1)
    print(s); out.write('>>> '+s+'\n')
