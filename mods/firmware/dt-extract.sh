set -e
X=<project>/vendor-fw/hy450-androidpctv/extracted
IMG="<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img"
O=~/ota-work/dt; mkdir -p $O
[ -f $X/sunxi.fex ] || PYTHONIOENCODING=utf-8 python3 <project>/device-audit/awimg_list.py "$IMG" $X sunxi.fex >/dev/null
echo "sunxi.fex magic: $(xxd -p -l4 $X/sunxi.fex)"
dtc -I dtb -O dts -q -o $O/sunxi.dts $X/sunxi.fex && echo "sunxi.dts $(wc -l < $O/sunxi.dts) lines"
# DTB inside the U-Boot boot_package (what U-Boot passes to the kernel)
python3 - $X/boot_package.fex $O <<'PY'
import sys, struct
b = open(sys.argv[1], 'rb').read(); out = sys.argv[2]
n = 0; i = 0
while True:
    i = b.find(b'\xd0\x0d\xfe\xed', i)
    if i < 0: break
    size = struct.unpack('>I', b[i+4:i+8])[0]
    if 1000 < size < 2_000_000:
        open(f'{out}/pkg_dtb{n}.dtb', 'wb').write(b[i:i+size]); print('boot_package dtb', n, 'at', hex(i), size); n += 1
    i += 4
PY
for f in $O/pkg_dtb*.dtb; do dtc -I dtb -O dts -q -o ${f%.dtb}.dts $f; done
cmp -s $O/pkg_dtb0.dtb $X/sunxi.fex && echo "boot_package dtb0 == sunxi.fex" || echo "boot_package dtb0 differs from sunxi.fex"
# dtbo overlays
python3 - $X/dtbo.fex $O <<'PY'
import sys, struct
b = open(sys.argv[1], 'rb').read(); out = sys.argv[2]
magic, total, hsz, esz, cnt, off = struct.unpack('>IIIIII', b[:24])
print('dtbo magic %x entries %d' % (magic, cnt))
for k in range(cnt):
    e = off + k * esz
    sz, o, idd, rev = struct.unpack('>IIII', b[e:e+16])
    open(f'{out}/dtbo{k}.dtb', 'wb').write(b[o:o+sz]); print(' dtbo', k, 'id', hex(idd), 'rev', rev, 'size', sz)
PY
for f in $O/dtbo*.dtb; do dtc -I dtb -O dts -q -o ${f%.dtb}.dts $f 2>/dev/null; done
ls $O
