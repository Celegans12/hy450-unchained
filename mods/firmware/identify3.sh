X=<project>/vendor-fw/hy450-androidpctv/extracted
W=~/ota-work/apctv
echo "== boot ramdisk: Magisk / su markers"
for r in $W/kernel/ramdisk.img; do
  lz4 -dc $r 2>/dev/null > $W/ramdisk.cpio || true
  cpio -it < $W/ramdisk.cpio 2>/dev/null | grep -iE 'magisk|\.backup|overlay\.d|su$' | head
  echo "ramdisk entries: $(cpio -it < $W/ramdisk.cpio 2>/dev/null | wc -l)"
done
# compare with stock 0523 ramdisk
python3 <project>/device-audit/kernel_extract.py ~/ota-work/new/boot.img $W/kernel0523 >/dev/null 2>&1
lz4 -dc $W/kernel0523/ramdisk.img 2>/dev/null > $W/ramdisk0523.cpio
echo "0523 ramdisk entries: $(cpio -it < $W/ramdisk0523.cpio 2>/dev/null | wc -l)"
diff <(cpio -it < $W/ramdisk0523.cpio 2>/dev/null | sort) <(cpio -it < $W/ramdisk.cpio 2>/dev/null | sort) | head
echo "== root-related files in system (compare with 0523)"
for path in /system/bin/wifi /system/bin/qw /system/xbin /system/bin/su /system/etc/init/qw.rc; do
  printf '%-28s apctv: %s\n' $path "$(debugfs -R "stat $path" $W/lp/system_a.img 2>/dev/null | grep -m1 -oE 'Mode: +[0-7]+' || echo absent)"
done
echo "== malware packages present?"
for d in app priv-app; do debugfs -R "ls -p /$d" $W/lp/product_a.img 2>/dev/null | awk -F/ '{print $6}' | grep -iE 'storeos|ota|expand|event|closedialog|hotack|tubesky|update' ; done
debugfs -R "ls -p /app" $W/lp/product_a.img 2>/dev/null | awk -F/ '{print $6}' | grep -v '^$' | tr '\n' ' '; echo
echo "== vmlinux"
[ -s $W/vmlinux ] || bzip2 -dc $X/vmlinux.fex > $W/vmlinux
file $W/vmlinux; echo "symbols: $(nm $W/vmlinux 2>/dev/null | wc -l)  debug sections: $(readelf -S $W/vmlinux 2>/dev/null | grep -c '\.debug_')"
echo "== vbmeta key/rollback"
for v in vbmeta vbmeta_system vbmeta_vendor; do python3 ~/ota-tools/avb/avbtool.py info_image --image $X/$v.fex 2>/dev/null | grep -E 'Public key \(sha1\)|Rollback Index:' | head -2 | sed "s/^/$v: /"; done
echo "== otacerts / platform key"
debugfs -R "dump /system/etc/security/otacerts.zip /tmp/oc.zip" $W/lp/system_a.img 2>/dev/null; unzip -l /tmp/oc.zip | tail -n +4 | head -2
debugfs -R "dump /system/framework/framework-res.apk /tmp/fr.apk" $W/lp/system_a.img 2>/dev/null; apksigner verify --print-certs /tmp/fr.apk 2>/dev/null | grep SHA-256
