import struct, os, subprocess, hashlib
mag = open('<project>/vendor-fw/hy450-androidpctv/extracted/boot.fex', 'rb').read()
st = bytearray(open(os.path.expanduser('~/ota-work/apctv/boot_stock.img'), 'rb').read())
vb = mag[36044800: 36044800 + 704]
open('/tmp/emb_vbmeta.img', 'wb').write(vb)
info = subprocess.run(['python3', os.path.expanduser('~/ota-tools/avb/avbtool.py'), 'info_image', '--image', '/tmp/emb_vbmeta.img'],
                      capture_output=True, text=True).stdout
print('\n'.join(l for l in info.splitlines() if any(k in l for k in ('Algorithm', 'Image Size', 'Partition Name', 'Salt', 'Digest', 'Prop'))))
assert 'd0f750661c1e0da76076a8988b71a8d2736f5dcd4edd1a11fa7222c85241e435' in info and '35717120' in info, 'embedded vbmeta is not the original'
ORIG = 35717120
st[ORIG: ORIG + 704] = vb
foot = bytearray(mag[-64:])
struct.pack_into('>QQQ', foot, 12, ORIG, ORIG, 704)
st[-64:] = foot
assert all(x == 0 for x in st[ORIG + 704: -64]), 'unexpected data between vbmeta and footer'
out = os.path.expanduser('~/ota-work/apctv/boot_july_stock.img')
open(out, 'wb').write(st)
feb = open('<project>/backup/partitions/boot_a.img', 'rb').read()
print('layout matches Feb stock (vbmeta at image end, footer fields):', feb[-64:][:12] == bytes(foot[:12]),
      struct.unpack('>QQQ', feb[-52:-28]), struct.unpack('>QQQ', bytes(foot[12:36])))
print('wrote', out, 'sha256', hashlib.sha256(st).hexdigest()[:16])
