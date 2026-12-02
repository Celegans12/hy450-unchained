set -e
X=<project>/vendor-fw/hy450-androidpctv/extracted
W=~/ota-work/apctv; mkdir -p $W
[ -f $W/super.img ] || simg2img $X/super.fex $W/super.img
python3 <project>/device-audit/lp_unpack.py $W/super.img $W/lp system_a vendor_a product_a | grep -v '_b '
for p in system vendor product; do
  f=$W/lp/${p}_a.img
  bp=$( [ $p = system ] && echo /system/build.prop || echo /build.prop )
  debugfs -R "cat $bp" $f 2>/dev/null | grep -E 'build.display.id|build.fingerprint|build.date=|security_patch|product.device|build.flavor|build.description|build.version.release=' | head -6 | sed "s/^/$p: /"
done
echo "== su / magisk / root markers in system and boot ramdisk"
for p in system vendor product; do debugfs -R "ls -p /system/xbin" $W/lp/${p}_a.img 2>/dev/null | grep -iE 'su|magisk' | head; done
debugfs -R "stat /system/bin/wifi" $W/lp/system_a.img 2>/dev/null | grep -m1 -E 'Mode|Type' || true
python3 <project>/device-audit/kernel_extract.py $X/boot.fex $W/kernel >/dev/null 2>&1 || true
(cd $W/kernel && (file ramdisk.img; lz4 -t ramdisk.img 2>/dev/null; true))
echo "== vmlinux"
[ -f $W/vmlinux ] || bzip2 -dc $X/vmlinux.fex > $W/vmlinux
file $W/vmlinux; readelf -S $W/vmlinux 2>/dev/null | grep -cE '\.debug_' | sed 's/^/debug sections: /'
nm $W/vmlinux 2>/dev/null | wc -l | sed 's/^/symbols: /'
echo "== vbmeta key/rollback"
for v in vbmeta vbmeta_system; do python3 ~/ota-tools/avb/avbtool.py info_image --image $X/$v.fex 2>/dev/null | grep -E 'Public key \(sha1\)|Rollback Index:' | sed "s/^/$v: /"; done
