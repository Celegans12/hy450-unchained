D=<project>/re/bootloader/work; cd $D; mkdir -p fw
python3 -I <project>/device-audit/awimg_list.py "<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img" fw boot0_nand.fex boot0_sdcard.fex u-boot.fex u-boot-crash.fex toc1.fex toc0.fex fes1.fex boot_package.fex cardscript.fex sunxi_gpt.fex dlinfo.fex arisc.fex sunxi_version.fex env.fex sys_config.fex sys_partition.fex board.fex config.fex usbtool.fex cardtool.fex >/dev/null
ls -la fw
cp ~/ota-work/current-bootloader/boot0_sdcard.fex fw/feb_boot0.bin; cp ~/ota-work/current-bootloader/u-boot.fex fw/feb_pkg.bin
for f in toc0 toc1 arisc sunxi_version u-boot-crash; do echo == $f; xxd fw/$f.fex; done
cat fw/cardscript.fex | tr -d '\r'
