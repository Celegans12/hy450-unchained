IMG=$(ls ~/fwdl/hy300pro_h713_apctv/x/*.img | head -1)
echo "######## $IMG ($(stat -c%s "$IMG"))"
O=~/fwdl/hy300pro_h713_apctv/ex; mkdir -p $O
python3 -I <project>/device-audit/awimg_list.py "$IMG" "$O" sunxi_version.fex sunxi.fex super.fex sys_config.fex | grep -E 'files:|init_boot|vendor_boot|super'
echo "-- version:"; strings $O/sunxi_version.fex
echo "-- board:"; strings $O/sunxi.fex | grep -iE 'h7[0-9][0-9]|tuna|sun50iw' | sort -u | head -6
echo "-- props:"; strings -n 12 $O/super.fex | grep -E '^ro\.(build\.(display\.id|fingerprint|version\.(release|security_patch)|date)|product\.(board|device|name|model)|board\.platform)=' | sort -u | head -20
