import struct,sys,hashlib
for p in sys.argv[1:]:
    d=open(p,'rb').read()
    magic,typ,size,algo,hs,ss=struct.unpack('<IIIIHH',d[:20])
    print(p.split('/')[-1], 'len',len(d),'magic %08x type %d img_size %d algo %08x hash %d sig %d'%(magic,typ,size,algo,hs,ss))
    off=20+hs+ss
    if typ==1:
        uuid=d[off:off+16]; ver=struct.unpack('<I',d[off+16:off+20])[0]
        print('  bootstrap uuid',uuid.hex(),'ta_version',ver); off+=20
    elif typ==2:
        print('  encrypted TA'); 
    body=d[off:]
    print('  body starts',body[:4], 'sha256(hdr+body)==hash?', hashlib.sha256(d[:20]+d[20+hs+ss:]).digest()==d[20:20+hs] )
    print('  hash[0:8]',d[20:28].hex())
