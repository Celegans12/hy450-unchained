V=~/ota-work/apctv/vmx/vmlinux
arm-linux-gnueabi-nm $V | grep -iE "sunxi_rtc_(reboot|restart|notif|set_bootmode)|rtc.*reboot|reboot.*rtc|misc_write|sunxi_reboot" | head
A=$(arm-linux-gnueabi-nm $V | grep -iE " t sunxi_rtc_reboot_handler| t sunxi_reboot_callback" | head -1 | cut -d' ' -f1)
echo addr $A
for f in $(arm-linux-gnueabi-nm $V | grep -iE "rtc.*reboot|reboot.*rtc" | awk '{print $1}' | head -2); do
 E=$(printf "%x" $((0x$f+0x200)))
 arm-linux-gnueabi-objdump -d --start-address=0x$f --stop-address=0x$E $V | head -150
done
