cd <project>/re/bootloader
python3 -I cmds.py work/items/boot_package_u-boot.bin > uboot_july_cmds.txt
python3 -I cmds.py work/items/feb_pkg_u-boot.bin > uboot_feb_cmds.txt
wc -l uboot_*_cmds.txt; awk '{print $2}' uboot_july_cmds.txt | tr '\n' ' '; echo; diff <(awk '{print $2}' uboot_feb_cmds.txt) <(awk '{print $2}' uboot_july_cmds.txt)
