import struct,sys,os,glob,datetime,zlib
B='<project>/re/display/out'
def hdr(p):
    d=open(p,'rb').read()
    if d[:3]!=b'TSE': return None
    typ=d[3]; hl,=struct.unpack_from('<H',d,4); ver,ts=struct.unpack_from('<II',d,6)
    pid,pad=struct.unpack_from('<HH',d,0x0e); ln,crc=struct.unpack_from('<II',d,0x12)
    return dict(type=typ,hlen=hl,ver=hex(ver),date=datetime.datetime.utcfromtimestamp(ts).isoformat(),pid=hex(pid),pad=pad,len=ln,size=len(d),crc=hex(crc),crc32_body=hex(zlib.crc32(d[0x1a:])),crc32_body2=hex(zlib.crc32(d[0x1a:])^0xffffffff))
for f in sorted(glob.glob(B+'/jul/mips/*.TSE')):
    print(os.path.basename(f), hdr(f))
    fb=f.replace('/jul/','/feb/')
    if open(f,'rb').read()!=open(fb,'rb').read(): print('   FEB:',hdr(fb))
# diff database
a=open(B+'/feb/mips/database.TSE','rb').read(); b=open(B+'/jul/mips/database.TSE','rb').read()
diffs=[i for i in range(len(a)) if a[i]!=b[i]]
print('database diff bytes',len(diffs))
# group
runs=[];s=None
for i in diffs:
    if s is None or i>e+16: 
        if s is not None: runs.append((s,e))
        s=i
    e=i
runs.append((s,e))
for s,e in runs[:60]:
    # find nearest preceding ascii name
    j=s; 
    ctx=b[max(0,s-200):s]
    import re
    names=re.findall(rb'[A-Za-z_][A-Za-z0-9_:]{5,}',ctx)
    print(hex(s),hex(e),'feb',a[s:e+1].hex()[:64],'jul',b[s:e+1].hex()[:64], names[-1:] )
