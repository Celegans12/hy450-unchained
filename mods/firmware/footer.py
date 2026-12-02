"""Inspect AVB footers and write the July stock boot with the correct footer.
AvbFooter (last 64 bytes): 'AVBf', u32 major, u32 minor, u64 original_image_size, u64 vbmeta_offset, u64 vbmeta_size."""
import struct, os, hashlib
def footer(b):
    f = b[-64:]
    if f[:4] != b'AVBf': return None
    maj, mnr, osz, voff, vsz = struct.unpack('>IIQQQ', f[4:36])
    return dict(major=maj, minor=mnr, orig=osz, voff=voff, vsz=vsz)
cur = open('<project>/backup/partitions/boot_a.img', 'rb').read()
mag = open('<project>/vendor-fw/hy450-androidpctv/extracted/boot.fex', 'rb').read()
st = bytearray(open(os.path.expanduser('~/ota-work/apctv/boot_stock.img'), 'rb').read())
fc, fm = footer(cur), footer(mag)
print('current stock (Feb) footer:', fc)
print('androidpctv magisk footer :', fm)
for name, b, f in (('feb', cur, fc), ('mag', mag, fm)):
    if f:
        vb = b[f['voff']: f['voff'] + f['vsz']]
        print(name, 'embedded vbmeta magic', vb[:4], 'len', len(vb), 'nonzero tail bytes', sum(1 for x in b[f['orig']:] if x))
# The footer's vbmeta (unsigned, hash descriptor for boot) is placed right after the original image.
# Build July stock footer: reuse Magisk's embedded vbmeta only if it still describes the ORIGINAL image.
if fm:
    vb = mag[fm['voff']: fm['voff'] + fm['vsz']]
    if b'boot' in vb:
        i = vb.find(b'boot')
    print('magisk footer orig size == signed image size?', fm['orig'] == 35717120, '| vbmeta offset', fm['voff'])
    if fm['orig'] == 35717120:
        st[fm['voff']: fm['voff'] + fm['vsz']] = vb
        st[-64:] = mag[-64:]
        open(os.path.expanduser('~/ota-work/apctv/boot_stock_footer.img'), 'wb').write(st)
        print('wrote boot_stock_footer.img with original footer; tail diff vs magisk image:',
              sum(1 for a, c in zip(st[36044800:], mag[36044800:]) if a != c))
