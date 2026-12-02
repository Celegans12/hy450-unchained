U=~/ota-work/apctv/ue_july
ls -la $U; file $U
strings -n 5 $U | grep -iE "boot0|uboot|u-boot|toc0|toc1|burn|checksum|check_sum|dram|0x2000|eGON|sunxi-package|mmcblk0|boot_package|BOOT0|offset|sector|sum" | sort -u | head -120
