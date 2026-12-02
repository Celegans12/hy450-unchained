cd ~/ota-work/dt
sed -n '1384,1400p' pkg_dtb1.dts; sed -n '1820,1835p' pkg_dtb1.dts
grep -n -A12 "chosen {" pkg_dtb1.dts | head -30
grep -n -iE "ir_boot|recovery|keyboard|gpadc|key_detect|power_key|ir_key" pkg_dtb1.dts | head -30
echo ---- sys_config
tr -d '\r' < <project>/re/bootloader/work/fw/sys_config.fex
