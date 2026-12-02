cd <project>/re/bootloader
U=work/items/boot_package_u-boot.bin
python3 -I xref.py $U 4a000000 'verifiedbootstate=%s' 30
