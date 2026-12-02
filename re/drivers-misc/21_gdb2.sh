#!/bin/bash
pkill -f addr2line 2>/dev/null
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/drivers-misc
cd /tmp
timeout 1500 gdb -q -batch -nx -ex "set pagination off" -ex "set print pretty off" \
 -ex "print info_class" -ex "print info_class_attrs" \
 -ex "print *sunxi_standby_class_attrs[0]" -ex "print *sunxi_standby_class_attrs[1]" \
 -ex "print misc_attribute_group" -ex "print *misc_attribute_group.attrs[0]" -ex "print *misc_attribute_group.attrs[1]" -ex "print *misc_attribute_group.attrs[2]" \
 -ex "print dump_reg_dev" -ex "print sunxi_dump" \
 -ex "print keyboard_verify" -ex "print gpadc_class_attrs[0].attr" \
 -ex "print sunxi_rtc_driver.driver.name" \
 -ex "info line time_to_wakeup_ms_store" \
 -ex "print sizeof(rc_map_sunxi)" \
 -ex "info variables rc_map_sunxi|sunxi_nec|ir_keymap|sunxi_ir_map" \
 -ex "info functions pm_|standby|suspend_ops|scene|dramfreq" \
 $V 2>&1 | grep -v "^$" | grep -vE "regulator|usb|snd|net|mmc|drm|wlan|bt|hci|scsi|ehci|ohci|sdio|i2c|spi|uart|serial|gmac|phy|codec|cpufreq|clk|ccu" > $O/21_gdb2.txt
