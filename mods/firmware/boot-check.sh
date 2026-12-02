cd ~/ota-work/apctv
echo "magisk recorded original SHA1: 432bc4efc7bebab9ec53ae843dcafc8143575df3"
echo "rebuilt full 64MiB : $(sha1sum < boot_stock.img | cut -c1-40)"
echo "rebuilt used 35717120: $(head -c 35717120 boot_stock.img | sha1sum | cut -c1-40)"
echo "== kernel in magisk boot vs objcopy of vmlinux"
python3 - <<'PY'
import struct
b = open('<project>/vendor-fw/hy450-androidpctv/extracted/boot.fex','rb').read()
ks = struct.unpack_from('<I', b, 8)[0]
open('/tmp/k_boot', 'wb').write(b[4096:4096+ks]); print('kernel in boot', ks)
PY
arm-none-eabi-objcopy --version >/dev/null 2>&1 && OC=arm-none-eabi-objcopy || OC=objcopy
$OC -O binary vmx/vmlinux /tmp/k_vmlinux 2>&1 | head -2
ls -l /tmp/k_boot /tmp/k_vmlinux
cmp /tmp/k_boot /tmp/k_vmlinux && echo "KERNEL IDENTICAL to vmlinux build" || cmp /tmp/k_boot /tmp/k_vmlinux | head -2
echo "== header fields magisk boot"
python3 - <<'PY'
import struct
b = open('<project>/vendor-fw/hy450-androidpctv/extracted/boot.fex','rb').read()
print('magic', b[:8], 'fields', [hex(x) for x in struct.unpack_from('<9I', b, 8)])
print('nonzero bytes in header after cmdline:', sum(1 for x in b[44+1536:4096] if x))
print('tail after used size nonzero:', sum(1 for x in b[36044800:] if x))
PY
