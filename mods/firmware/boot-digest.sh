X=<project>/vendor-fw/hy450-androidpctv/extracted
python3 ~/ota-tools/avb/avbtool.py info_image --image $X/vbmeta.fex | grep -A8 'Hash descriptor' | grep -E 'Partition Name|Salt|Digest|Image Size'
SALT=$(python3 ~/ota-tools/avb/avbtool.py info_image --image $X/vbmeta.fex | grep -A8 'Hash descriptor' | awk '/Partition Name/{p=$3} /Salt/{if(p=="boot")print $2}')
echo "boot salt: $SALT"
python3 - "$SALT" <<'PY'
import hashlib, sys, os
salt = bytes.fromhex(sys.argv[1])
for label, path in (('rebuilt stock', os.path.expanduser('~/ota-work/apctv/boot_stock.img')),
                    ('androidpctv magisk', '<project>/vendor-fw/hy450-androidpctv/extracted/boot.fex')):
    d = open(path, 'rb').read(35717120)
    print(f'{label:20s} salted digest {hashlib.sha256(salt + d).hexdigest()}')
print('signed (vbmeta)      d0f750661c1e0da76076a8988b71a8d2736f5dcd4edd1a11fa7222c85241e435')
PY
