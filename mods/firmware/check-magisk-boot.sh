cd ~/ota-work/apctv
sha256sum boot_july_magisk31.img
python3 <project>/device-audit/kernel_extract.py boot_july_magisk31.img km >/dev/null 2>&1
cmp -s km/kernel.zImage kernel/kernel.zImage && echo "kernel: unchanged vs July stock" || echo "kernel: CHANGED"
lz4 -dc km/ramdisk.img > km/rd.cpio
echo "ramdisk entries added/changed by Magisk:"
cpio -it < km/rd.cpio 2>/dev/null | grep -E '^(\.backup|overlay\.d|init$)'
python3 - <<'PY'
import struct
b = open('boot_july_magisk31.img', 'rb').read()
print('AVB footer magic', b[-64:-60], 'orig/vbmeta offset/size', struct.unpack('>QQQ', b[-52:-28]))
PY
