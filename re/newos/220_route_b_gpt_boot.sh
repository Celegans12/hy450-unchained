#!/bin/bash
# Route B (2026-12-11): the whole-eMMC GPT and the hy450_boot filesystem image. Offline: writes only files under
# ~/build/h713/emmc-b/ and device-audit/emmc-install-20261211/route-b/. Run in WSL as root.
#  GPT: disk GUID, size and protective MBR of this projector's eMMC (stock's sector 0), 56-entry table in LBA 2-15
#       (ends before the SPL at LBA 16), first usable 73728 (the raw area 0-36 MiB stays outside every partition):
#       1 hy450_boot 128M | 2 hy450_system 4G | 3 hy450_vendor 512M | 4 hy450_metadata 16M | 5 hy450_userdata rest
#       (GUIDs of the 2026-12-07 plan; hy450_boot's is the boot_part_uuid on the kernel cmdline).
#  hy450_boot (ext4, 128 MiB, from 2e's boot partition): Image + hy450.dtb (2e = chain inputs), the extended
#       ramdisk (chain-work: /hy450/preinit, busybox, hy450log, display modules), boot.scr/boot.cmd, the vendor
#       display files (mips/, bootlogo.bmp, fastbootlogo.bmp from bootloader_b) and panel files (Reserve0_b).
set -euo pipefail
R=<project>; B=~/build/h713; O=$B/emmc-b; OUT=$R/device-audit/emmc-install-20261211/route-b
CW=$B/chain-work; PL=$B/emmc-plan/payload; MK=$B/mainline/build/uboot-hy450-emmc/tools/mkimage
SECTORS=61472768; DISKGUID=ab6f3888-569a-4926-9668-80941dcb40bc
G_BOOT=8f7f8aa6-0b4d-4bdc-9fc5-822566118b17; G_SYS=075a1f4f-d818-4595-8977-21989d1459d7
G_VEN=9dc5ac8a-370c-485f-bbc5-976eccef1617; G_META=8074234b-d17c-49aa-b1ce-43982128fde4
G_DATA=e579bbcf-ff0c-43e7-aaf7-9b6f063ed41f
rm -rf $O; mkdir -p $O $OUT

echo "== GPT"
M=$O/gpt-model.img; truncate -s $((SECTORS * 512)) $M
sgdisk -o -U $DISKGUID -S 56 $M >/dev/null
sgdisk -a 2048 \
  -n 1:73728:+128M -c 1:hy450_boot     -t 1:8300 -u 1:$G_BOOT \
  -n 2:0:+4G       -c 2:hy450_system   -t 2:8300 -u 2:$G_SYS \
  -n 3:0:+512M     -c 3:hy450_vendor   -t 3:8300 -u 3:$G_VEN \
  -n 4:0:+16M      -c 4:hy450_metadata -t 4:8300 -u 4:$G_META \
  -n 5:0:0         -c 5:hy450_userdata -t 5:8300 -u 5:$G_DATA $M >/dev/null
python3 $R/re/newos/gpt_first_usable.py $M 73728
dd if=$R/backup/emmc-head-2713MiB.img of=$M bs=512 count=1 conv=notrunc status=none   # stock protective MBR
sgdisk -v $M | sed -n '1,3p'
sgdisk -p $M | tail -7
dd if=$M of=$OUT/gpt-primary-lba0-15.bin bs=512 count=16 status=none
dd if=$M of=$OUT/gpt-backup-lba61472753-61472767.bin bs=512 skip=61472753 count=15 status=none
python3 - $OUT/gpt-primary-lba0-15.bin $OUT/gpt-backup-lba61472753-61472767.bin $R/backup/emmc-head-2713MiB.img <<'EOF'
import sys, struct, zlib, uuid
p = open(sys.argv[1], 'rb').read(); b = open(sys.argv[2], 'rb').read(); stock = open(sys.argv[3], 'rb').read(512)
def hdr(h):
    x = bytearray(h[:92]); c = struct.unpack('<I', x[16:20])[0]; x[16:20] = b'\0' * 4
    n, sz, ec = struct.unpack('<III', h[80:92])
    return zlib.crc32(bytes(x)) == c, n, sz, ec, struct.unpack('<QQQQ', h[24:56]), struct.unpack('<Q', h[72:80])[0], str(uuid.UUID(bytes_le=h[56:72]))
ok1, n, sz, ec, f1, e1, g1 = hdr(p[512:1024]); ok2, n2, sz2, ec2, f2, e2, g2 = hdr(b[-512:])
ents = p[1024:1024 + n * sz]
assert ok1 and ok2, 'header CRC'
assert zlib.crc32(ents) == ec == ec2 and b[:n * sz] == ents, 'entry CRC / copies differ'
assert n == 56 and 2 + (n * sz + 511) // 512 <= 16, 'table must end before LBA 16'
assert f1[2] == 73728 and f2[2] == 73728, 'first usable'
assert p[:512] == stock, 'MBR'
assert g1 == g2 == 'ab6f3888-569a-4926-9668-80941dcb40bc', 'disk GUID'
assert p[1024 + n * sz:] == bytes(len(p) - 1024 - n * sz), 'LBA after the table not zero'
print('GPT checks OK: CRCs, 56 entries in LBA 2-15, first usable 73728, stock MBR, disk GUID, entries', e1, e2)
for i in range(n):
    e = ents[i * 128:(i + 1) * 128]
    if e[:16] != bytes(16):
        s, t = struct.unpack('<QQ', e[32:48])
        print(f'  {i+1} {e[56:128].decode("utf-16le").rstrip(chr(0)):16} {s:>9}-{t:>9} {(t-s+1)//2048:>6} MiB {uuid.UUID(bytes_le=e[16:32])}')
EOF
read DSTART DEND < <(sgdisk -i 5 $M | awk '/First sector/{s=$3} /Last sector/{e=$3} END{print s, e}')
DATA_MB=$(( (DEND - DSTART + 1) / 2048 )); echo "hy450_userdata: $DATA_MB MiB usable for the filesystem"
echo $DATA_MB > $OUT/userdata-mib.txt

echo "== hy450_boot"
I=$O/hy450_boot.raw
cp $PL/hy450_boot.raw $I
e2fsck -fy $I >/dev/null; resize2fs $I 128M | tail -1; e2fsck -fn $I | tail -1
mkdir -p $O/mnt; mount -o loop $I $O/mnt
rm -rf $O/mnt/extlinux; rm -f $O/mnt/ramdisk.img
cp $CW/ramdisk.img $O/mnt/ramdisk.img
[ "$(sha256sum < $O/mnt/Image | cut -c1-64)" = "$(sha256sum < $B/hy450-kernel/Image | cut -c1-64)" ] || { echo "Image differs from the staged kernel"; exit 1; }
[ "$(sha256sum < $O/mnt/hy450.dtb | cut -c1-64)" = "$(sha256sum < $CW/base.dtb | cut -c1-64)" ] || { echo "DTB differs from the chain base DTB"; exit 1; }
for p in bootloader_b Reserve0_b; do mkdir -p $O/$p; mount -o ro,loop $R/backup-20261202/$p.img $O/$p; done
mkdir -p $O/mnt/mips; cp $O/bootloader_b/mips/* $O/mnt/mips/; cp $O/bootloader_b/bootlogo.bmp $O/bootloader_b/fastbootlogo.bmp $O/mnt/
cp $O/Reserve0_b/panel_config.ini $O/Reserve0_b/pq_colortemp.ini $O/mnt/
(cd $O/bootloader_b && sha256sum mips/* bootlogo.bmp fastbootlogo.bmp) > $O/vendor.sums
# Boot logo (2026-12-11, user): the androidtv wordmark instead of Magcubic's, placed where the one-frame boot
# animation (device/magcubic/hy450/bootanimation) draws it, so one logo stays from power-on to the home screen.
LOGO=$R/mods/android-hy450/device/magcubic/hy450/bootanimation/bootlogo.bmp
[ -f $LOGO ] && cp $LOGO $O/mnt/bootlogo.bmp && echo "bootlogo.bmp: androidtv ($(sha256sum < $LOGO | cut -c1-8))"
(cd $O/Reserve0_b && sha256sum panel_config.ini pq_colortemp.ini) >> $O/vendor.sums
umount $O/bootloader_b $O/Reserve0_b
CMDLINE=$(sed 's/ loglevel=3 quiet drm_client_lib.active=$//' $CW/cmdline-emmc)
echo "$CMDLINE" | grep -q "androidboot.boot_part_uuid=$G_BOOT" || { echo "cmdline does not name hy450_boot's GUID"; exit 1; }
# Quiet boot by default since 2026-12-11 (verified on the device: boot-quiet.scr c1681f7d); VERBOSE=1 for kernel text
# on the panel (console=tty0 loglevel=7), as on the first eMMC boot. The boot logs on hy450_boot are written either way.
if [ "${VERBOSE:-0}" = 1 ]; then BOOTARGS="$CMDLINE console=tty0 printk.devkmsg=on loglevel=7 log_buf_len=4M"
else BOOTARGS="$CMDLINE printk.devkmsg=on log_buf_len=4M loglevel=3 quiet drm_client_lib.active="; fi
cat > $O/mnt/boot.cmd <<EOC
echo "HY450: Android from the eMMC (route B)"
setenv bootargs "$BOOTARGS"
ext4load mmc 1:1 0x40080000 Image
ext4load mmc 1:1 0x4FA00000 hy450.dtb
ext4load mmc 1:1 0x4FF00000 ramdisk.img
booti 0x40080000 0x4FF00000:\${filesize} 0x4FA00000
echo "HY450: booti failed"
run fel
EOC
$MK -A arm64 -O linux -T script -C none -n "hy450 emmc boot" -d $O/mnt/boot.cmd $O/mnt/boot.scr >/dev/null
KSZ=$(stat -c %s $O/mnt/Image); [ $((0x40080000 + KSZ + 0x800000)) -lt $((0x43100000)) ] || { echo "kernel too big for 0x40080000"; exit 1; }
(cd $O/mnt && sha256sum -c $O/vendor.sums --quiet) && echo "vendor display files copied and verified ($(ls $O/mnt/mips | wc -l) in mips/)"
ls -la $O/mnt; df -h $O/mnt | tail -1
cat $O/mnt/boot.cmd
umount $O/mnt; e2fsck -fn $I | tail -1
echo "hy450_boot.raw $(stat -c %s $I) bytes"
