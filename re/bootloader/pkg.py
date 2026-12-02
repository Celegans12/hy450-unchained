import struct, sys, os
def sum32(b):
    b=b+b'\0'*((-len(b))%4); return sum(struct.unpack('<%dI'%(len(b)//4),b))&0xffffffff
for fn in sys.argv[1:-1]:
    out=sys.argv[-1]
    b=open(fn,'rb').read()
    name=b[:16].split(b'\0')[0]
    magic,add_sum,serial,status,nr,valid,vmain,vsub=struct.unpack_from('<8I',b,16)
    end=b[0x3c:0x40]
    print('==',fn,len(b),name,'magic %08x add_sum %08x serial %x status %x items %d valid_len %d (%#x) ver %d.%d end %r'%(magic,add_sum,serial,status,nr,valid,valid,vmain,vsub,end))
    bb=bytearray(b[:valid]); struct.pack_into('<I',bb,20,0x5F0A6C39)
    print('  checksum: sum32(valid_len bytes, add_sum:=0x5F0A6C39) = %08x %s'%(sum32(bytes(bb)),'OK' if sum32(bytes(bb))==add_sum else 'BAD'))
    tag=os.path.basename(fn).split('.')[0]
    for i in range(nr):
        o=0x40+i*0x170
        iname=b[o:o+64].split(b'\0')[0].decode()
        doff,dlen,enc,typ,run,idx=struct.unpack_from('<6I',b,o+64)
        iend=b[o+0x16c:o+0x170]
        d=b[doff:doff+dlen]
        print('  item %-10s off %#8x len %#8x (%7d) enc %d type %d run_addr %#010x index %d end %r head %s'%(iname,doff,dlen,dlen,enc,typ,run,idx,iend,d[:16].hex()))
        open(os.path.join(out,'%s_%s.bin'%(tag,iname)),'wb').write(d)
