#!/usr/bin/env python3
# Extract sysfs attribute names/modes from vmlinux + map to source file via addr2line.
import struct, subprocess, re, sys, os
V=os.path.expanduser('~/ota-work/apctv/vmx/vmlinux')
OUT='<project>/re/drivers-misc/09_attrs.txt'
f=open(V,'rb'); data=f.read()
e_shoff=struct.unpack_from('<I',data,0x20)[0]; e_shentsize,e_shnum,e_shstrndx=struct.unpack_from('<HHH',data,0x2e)
secs=[]
for i in range(e_shnum):
    nm,typ,flg,addr,off,size=struct.unpack_from('<IIIIII',data,e_shoff+i*e_shentsize)
    secs.append((addr,off,size,typ))
def rd(addr,n):
    for a,o,s,t in secs:
        if a and a<=addr<a+s and t!=8:
            return data[o+addr-a:o+addr-a+n]
    return None
def cstr(addr):
    b=rd(addr,128)
    if not b: return None
    b=b.split(b'\0')[0]
    try: return b.decode()
    except: return None
nm=subprocess.run(['arm-linux-gnueabi-nm','-S',V],capture_output=True,text=True).stdout
syms=[]
for l in nm.splitlines():
    p=l.split()
    if len(p)==4 and p[2] in 'dDrR' and re.search(r'(^dev_attr_|^class_attr_|^driver_attr_|^bus_attr_|_attr$|_attribute$|^sensor_dev_attr_|_attr_\w+$)',p[3]):
        syms.append((int(p[0],16),p[3]))
addrs='\n'.join(hex(a) for a,_ in syms)
a2l=subprocess.run(['arm-linux-gnueabi-addr2line','-e',V],input=addrs,capture_output=True,text=True).stdout.splitlines()
with open(OUT,'w') as o:
    for (a,n),src in zip(syms,a2l):
        b=rd(a,8)
        if not b: continue
        np_,mode=struct.unpack_from('<IH',b)
        name=cstr(np_)
        if name is None: continue
        src=re.sub(r'.*/linux-5\.4/','',src)
        o.write(f'{oct(mode):>7} {name:30} {n:45} {src}\n')
