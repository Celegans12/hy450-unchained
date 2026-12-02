V=~/ota-work/apctv/vmx/vmlinux
ls -la $V
arm-linux-gnueabi-nm $V 2>/dev/null | grep -iE "reboot_mode|sunxi_reboot|sunxi_restart|rtc_reboot|reboot_flag|bootmode" | head -20
strings -n 4 $V | grep -E "^(efex|uboot|bootloader|recovery|fastboot|sysrecovery|boot-recovery|usb-recovery)$|reboot.*mode|mode-" | sort | uniq -c | head -30
grep -n -B3 -A12 "reboot-mode\|reboot_mode\|sunxi-reboot" ~/ota-work/dt/sunxi.dts | head -40
