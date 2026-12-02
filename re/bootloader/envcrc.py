import zlib, struct, sys
for fn in sys.argv[1:]:
    b=open(fn,'rb').read()
    st=struct.unpack_from('<I',b,0)[0]
    print('==',fn,'size',len(b),'stored crc %08x'%st, 'byte4 %02x'%b[4])
    # find end of env data (double NUL)
    for hdr in (4,5):
        for size in (0x8000,0x10000,0x20000,0x40000,len(b)):
            if size>len(b): continue
            c=zlib.crc32(b[hdr:size])&0xffffffff
            if c==st: print('  MATCH: crc32(b[%d:%#x])'%(hdr,size))
    data=b[4:]
    end=data.find(b'\0\0')
    print('  data len (to double NUL) =',end, ' nonzero tail after that:', any(data[end+2:0x20000]))
