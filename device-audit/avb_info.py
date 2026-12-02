"""Print AVB hashtree/hash descriptors from vbmeta images (read-only)."""
import struct, sys
for path in sys.argv[1:]:
    b = open(path, 'rb').read()
    if b[:4] != b'AVB0': print(path, 'not AVB'); continue
    auth, aux = struct.unpack('>QQ', b[12:28])
    doff, dsize = struct.unpack('>QQ', b[96:112])
    base = 256 + auth + doff
    i = base
    while i < base + dsize:
        tag, n = struct.unpack('>QQ', b[i:i+16]); body = b[i+16:i+16+n]
        if tag == 1:  # hashtree
            (dmv, img_sz, tree_off, tree_sz, dbs, hbs, fec_roots, fec_off, fec_sz) = struct.unpack('>IQQQIIIQQ', body[:56])
            alg = body[56:88].rstrip(b'\0').decode()
            pnl, sl, rdl, flags = struct.unpack('>IIII', body[88:104])
            rest = body[164:]
            pn = rest[:pnl].decode(); salt = rest[pnl:pnl+sl]; root = rest[pnl+sl:pnl+sl+rdl]
            print(f'{path.split("/")[-1]}: HASHTREE {pn} image_size={img_sz} ({img_sz//4096} blocks) tree_off={tree_off} alg={alg} salt={salt.hex()} root={root.hex()}')
        elif tag == 2:  # hash
            img_sz = struct.unpack('>Q', body[:8])[0]; alg = body[8:40].rstrip(b'\0').decode()
            pnl, sl, dl = struct.unpack('>III', body[40:52]); rest = body[112:]
            print(f'{path.split("/")[-1]}: HASH {rest[:pnl].decode()} size={img_sz} digest={rest[pnl+sl:pnl+sl+dl].hex()[:16]}..')
        elif tag == 4:  # chain
            rl, pnl = struct.unpack('>II', body[:8])
            print(f'{path.split("/")[-1]}: CHAIN -> {body[76:76+pnl].decode()}')
        i += 16 + n
