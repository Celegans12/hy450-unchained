cd <project>/re/bootloader/work
for i in monitor scp optee dtb u-boot; do printf "%s: " $i; cmp items/boot_package_$i.bin items/feb_pkg_$i.bin >/dev/null && echo identical || echo differ; done
python3 -I - <<'P'
import struct
for fn in ['items/boot_package_u-boot.bin','items/feb_pkg_u-boot.bin']:
    b=bytearray(open(fn,'rb').read()); st=struct.unpack_from('<I',b,12)[0]; ln=struct.unpack_from('<I',b,0x18)[0]
    struct.pack_into('<I',b,12,0x5F0A6C39); s=sum(struct.unpack('<%dI'%(ln//4),b[:ln]))&0xffffffff
    print(fn,'stored %08x calc %08x'%(st,s), 'OK' if s==st else 'BAD')
P
strings -n 6 items/boot_package_u-boot.bin > ../uboot_july_strings.txt
strings -n 6 items/feb_pkg_u-boot.bin > ../uboot_feb_strings.txt
wc -l ../uboot_*_strings.txt
grep -m3 "U-Boot 20" ../uboot_*_strings.txt
strings -n 6 items/boot_package_optee.bin | grep -iE "^[0-9]\.[0-9]|optee_os|3\.[0-9]" | head
strings -n 4 items/boot_package_scp.bin | head -20
