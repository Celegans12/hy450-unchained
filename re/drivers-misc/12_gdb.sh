#!/bin/bash
V=~/ota-work/apctv/vmx/vmlinux
O=<project>/re/drivers-misc
cd /tmp
timeout 1500 gdb -q -batch -nx \
 -ex "set pagination off" -ex "set print pretty on" -ex "set print symbol on" \
 -ex "print sunxi_standby_class_attrs" \
 -ex "print gpadc_class_attrs" \
 -ex "print keyboard_class_attrs" \
 -ex "print keyboard_class" \
 -ex "print gpadc_class" \
 -ex "print sunxi_standby_class" \
 -ex "print sunxi_smc_device" \
 -ex "print soc_info_device" \
 -ex "print dump_reg_dev" \
 -ex "print sunxi_bootevent_fops" \
 -ex "print sunxi_ir_match" \
 -ex "print sunxi_ir_recv_of_match" \
 -ex "print sunxi_ir_proc_fops" \
 -ex "print sunxi_keyboard_of_match" \
 -ex "print sunxi_sid_of_match" \
 -ex "print sunxi_remap_fops" \
 -ex "info line sunxi_ir_probe" \
 -ex "info line sunxi_ir_recv_probe" \
 -ex "info line init_sunxi_ir_map" \
 -ex "info line sys_info_show" \
 -ex "info line soc_info_ioctl" \
 -ex "info line sunxi_smc_ioctl" \
 -ex "info line sunxi_bootevent_write" \
 -ex "info line sunxi_memremap_ioctl" \
 -ex "info line sunxi_sid_read" \
 -ex "info line keyboard_verify_store" \
 -ex "info functions sunxi_ir" \
 -ex "info variables sunxi_ir" \
 -ex "info functions ^ir_" \
 -ex "info variables ^ir_" \
 -ex "info functions standby" \
 -ex "info functions sysinfo|sys_info|soc_info|chipid" \
 -ex "info variables sys_info|soc_info|chipid|sysinfo" \
 $V > $O/12_gdb.txt 2>&1
