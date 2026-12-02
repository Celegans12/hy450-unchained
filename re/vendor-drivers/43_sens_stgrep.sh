#!/bin/bash
# Compare the ST PID headers with what the vendor glue uses.
cd ~/tools/bsp
H=lsm6dsr-pid/lsm6dsr_reg.h
grep -nE "lsm6dsr_ctx_t|} stmdev_ctx_t|mdelay|lsm6dsr_device_id_get|lsm6dsr_aux_status_reg_get|lsm6dsr_status_spiaux_t|LSM6DSR_XL_ODR_104Hz|LSM6DSR_GY_ODR_104Hz|LSM6DSR_LP_ODR_DIV_20|LSM6DSR_I3C_DISABLE |hp_path_on_out_set|filter_lp2_set|axis3bit16_t|LSM6DSR_4g|LSM6DSR_2000dps" $H | head -40
echo ---; grep -n "^int32_t lsm6dsr_device_id_get\|^int32_t lsm6dsr_aux_status_reg_get" lsm6dsr-pid/lsm6dsr_reg.c
echo ---; H=lsm6dsv-pid/lsm6dsv_reg.h
grep -nE "} stmdev_ctx_t|mdelay|LSM6DSV_ODR_AT_60Hz|axis3bit16_t|lsm6dsv_status_reg_t|lsm6dsv_status_reg_get|lsm6dsv_acceleration_raw_get|lsm6dsv_angular_rate_raw_get|LSM6DSV_4g|LSM6DSV_2000dps|lsm6dsv_reset_t|LSM6DSV_READY" $H | head -30
echo ---; grep -n "^int32_t lsm6dsv_device_id_get\|^int32_t lsm6dsv_status_reg_get" lsm6dsv-pid/lsm6dsv_reg.c
echo ---; grep -n -m4 -iE "^#+ |v[0-9]+\.[0-9]+" lsm6dsr-pid/Release_Notes.md lsm6dsv-pid/Release_Notes.md
