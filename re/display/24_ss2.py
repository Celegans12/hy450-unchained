import struct,math,collections,re,json,zlib
E='<project>/backup/emmc-head-2713MiB.img'
f=open(E,'rb'); f.seek(0x600000); ss=f.read(0x10000)
def ent(b):
    c=collections.Counter(b); n=len(b); return -sum(v/n*math.log2(v/n) for v in c.values())
for i in range(2,14,2):
    blk=ss[i*0x1000:(i+1)*0x1000]
    name=blk[8:72].split(b'\0')[0].decode()
    ln=struct.unpack_from('<I',blk,96)[0]; d=blk[100:100+ln]
    tail=blk[0xc60:0xc68]
    print(f'{name:16s} len={ln} entropy={ent(d):.2f} head={d[:12]!r}'[:110] if name.startswith('hdcpkey') and 'hash' not in name else f'{name:16s} len={ln} entropy={ent(d):.2f}', 'tail@c60=',tail.hex(), 'crc32(data)=',hex(zlib.crc32(d)))
    if name=='hdcpkey' or name=='hdcpkeyV22':
        # inner structure: look for sub-length & randomness of rest
        print('    inner after 16B header: entropy',round(ent(d[16:]),2), 'bytes',len(d)-16)
    if name=='wifiBleDatas':
        try:
            j=json.loads(d.decode()); print('    JSON keys:',list(j.keys()) if isinstance(j,dict) else type(j), {k:(len(str(v))) for k,v in (j.items() if isinstance(j,dict) else [])})
        except Exception as e: print('    not json',e, re.findall(r'"([A-Za-z_]+)"\s*:',d.decode('latin1')))
    if name=='snum': print('    snum format: 4 letters + digits, length',ln, 'prefix',d[:4])
