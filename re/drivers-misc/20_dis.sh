#!/bin/bash
D=<project>/re/drivers-misc
python3 $D/20_dis.py $D/20_dis_ir.txt sunxi_ir_protocol_read sunxi_ir_recv_probe sunxi_ir_recv_irq sunxi_ir_recv_suspend sunxi_ir_recv_resume init_sunxi_ir_map ir_key_poll
python3 $D/20_dis.py $D/20_dis_sysinfo.txt sys_info_show soc_info_ioctl sunxi_smc_ioctl sunxi_sys_info_init sunxi_smc_init sunxi_smc_readl sunxi_smc_writel sunxi_get_soc_chipid
python3 $D/20_dis.py $D/20_dis_misc.txt time_to_wakeup_ms_store sunxi_standby_debug_init keyboard_verify_store sunxi_bootevent_write sunxi_gpadc_init sunxi_remap_init misc_dump_reg_init sunxi_dump_init sunxi_arisc_rpm_probe sunxi_tvsystem_probe
ls -la $D/20_dis_*.txt
