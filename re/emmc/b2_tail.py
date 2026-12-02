import struct
for k,p in [('dtbo_a','<project>/backup/partitions/dtbo_a.img'),('july','<project>/vendor-fw/hy450-androidpctv/extracted/dtbo.fex')]:
    d=open(p,'rb').read()
    nz=[i for i in range(1028,len(d)) if d[i]]
    print(k,'nonzero after 1028:',len(nz),'first',hex(nz[0]) if nz else None,'last',hex(nz[-1]) if nz else None)
    ft=d[-64:]
    print('  footer',ft[:4],struct.unpack('>4s2I3Q',ft[:4+8+24]) )
    _,maj,mi,osz,vo,vs=struct.unpack('>4s2I3Q',ft[:36])
    vb=d[vo:vo+vs]; print('  vbmeta@',hex(vo),vs,vb[:4])
    a,b2,c=struct.unpack('>QQQ',vb[12:36]); alg=struct.unpack('>I',vb[0x48:0x4c])[0]
    print('  auth_size',a,'aux_size',b2,'alg',alg)
    import re
    print('  strings',[s for s in re.findall(rb'[ -~]{6,}',vb)][:20])
    print('  rollback/flags', vb[0x70:0x80].hex())
