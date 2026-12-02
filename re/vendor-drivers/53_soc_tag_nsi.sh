#!/bin/bash
R=<project>/re/vendor-drivers
python3 -I $R/53_soc_linetag.py $R/src-reconstructed/drivers/bus/sunxi_nsi.c \
 'int notrace nsi_port_setmode=111' 'int notrace nsi_port_setpri=133' 'int notrace nsi_port_setqos=159' \
 'int notrace nsi_port_setio=185' 'int notrace nsi_port_set_abs_bwl(=208' 'int notrace nsi_port_set_abs_bwlen=258' \
 'static ssize_t nsi_pmu_latency_show=667' 'static ssize_t nsi_pmu_latency_aver_show=712' \
 'static ssize_t nsi_available_pmu_show=733' 'static ssize_t nsi_show_value=827' 'static ssize_t nsi_store_value=879' \
 'static SENSOR_DEVICE_ATTR(port_mode=931' 'static struct attribute *nsi_attributes=959' 'static struct attribute_group nsi_group=975' \
 'static const struct attribute_group *nsi_groups=979' 'static int nsi_pmu_probe=984' 'static int nsi_pmu_remove=1014' \
 'static int sunxi_nsi_suspend=1028' 'static int sunxi_nsi_resume=1035' 'static const struct dev_pm_ops=1045' \
 'static struct platform_driver nsi_pmu_driver=1055' 'static long nsi_ioctl=1072' 'static const struct file_operations nsi_fops=1099' \
 'static int nsi_pmu_init=1107' 'static void nsi_pmu_exit=1152' 'device_initcall=1160' \
 'static int nsi_probe=~446 (inlined into nsi_pmu_probe)' 'static int nsi_init=~598 (inlined)' 'static unsigned int nsi_get_value=~745 (inlined)' 'static unsigned int nsi_set_value=~845 (inlined)'
