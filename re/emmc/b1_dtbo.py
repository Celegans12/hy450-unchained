import struct, hashlib, sys, os
P={'dtbo_a':'<project>/backup/partitions/dtbo_a.img','dtbo_b':'<project>/backup/partitions/dtbo_b.img','july':'<project>/vendor-fw/hy450-androidpctv/extracted/dtbo.fex'}
OUT='<project>/re/emmc/dtbo/'
os.makedirs(OUT,exist_ok=True)
for k,p in P.items():
    d=open(p,'rb').read()
    mg,tot,hs,es,cnt,eo,pg,ver=struct.unpack('>8I',d[:32])
    last=max(i for i in range(len(d)) if d[i]) if any(d) else 0
    print(f'== {k} file={len(d)} sha={hashlib.sha256(d).hexdigest()[:16]} magic={mg:#x} total={tot} hdr={hs} esz={es} count={cnt} eoff={eo} page={pg} ver={ver} last_nonzero={last}')
    print('   content sha (total_size bytes)', hashlib.sha256(d[:tot]).hexdigest()[:16])
    for i in range(cnt):
        e=d[eo+i*es:eo+(i+1)*es]
        sz,off,id_,rev,c0,c1,c2,c3=struct.unpack('>8I',e[:32])
        blob=d[off:off+sz]
        print(f'   entry{i} off={off} size={sz} id={id_:#x} rev={rev:#x} custom={c0:#x},{c1:#x},{c2:#x},{c3:#x} fdtmagic={blob[:4].hex()} sha={hashlib.sha256(blob).hexdigest()[:16]}')
        open(f'{OUT}{k}_{i}.dtb','wb').write(blob)
