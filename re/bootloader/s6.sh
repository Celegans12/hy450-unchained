cd <project>/re/bootloader/work
F=<project>/vendor-fw/hy450-androidpctv/extracted
echo "vendor_boot hdr:"; xxd -l 64 $F/vendor_boot.fex; dd if=$F/vendor_boot.fex bs=1 skip=28 count=2048 2>/dev/null | tr -d '\0' ; echo
echo "boot hdr cmdline:"; dd if=$F/boot.fex bs=1 skip=44 count=1536 2>/dev/null | tr -d '\0'; echo
grep -n "bootargs\|selinux" ~/ota-work/dt/pkg_dtb1.dts ~/ota-work/dt/pkg_dtb0.dts | head
grep -n -a -o "androidboot.selinux[^ ]*" ../uboot_july_strings.txt items/boot_package_dtb.bin | head
