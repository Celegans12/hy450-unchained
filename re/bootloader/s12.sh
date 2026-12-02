cd ~/ota-work/dt
grep -n -B2 -A12 "target {" pkg_dtb1.dts | head -40
grep -n -A6 "platform {" pkg_dtb1.dts | head -20
grep -n -A10 "box_start_os\|ir_boot_recovery" pkg_dtb1.dts | head -30
diff <(dtc -I dtb -O dts <project>/re/bootloader/work/items/feb_pkg_dtb.bin 2>/dev/null) <(dtc -I dtb -O dts <project>/re/bootloader/work/items/boot_package_dtb.bin 2>/dev/null) > <project>/re/bootloader/out_pkgdtb_feb_vs_july.diff; wc -l <project>/re/bootloader/out_pkgdtb_feb_vs_july.diff
cmp ~/ota-work/dt/pkg_dtb1.dtb <project>/re/bootloader/work/items/boot_package_dtb.bin && echo pkg_dtb1=july-boot_package-dtb
