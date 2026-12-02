#!/bin/bash
# who calls the exported motor functions; inlined functions in the CU
. <project>/mods/kernel/env.sh >/dev/null 2>&1
V=~/ota-work/apctv/vmx/vmlinux
GDB=$(command -v gdb-multiarch || command -v ${CROSS_COMPILE}gdb || command -v gdb)
echo "gdb=$GDB"
$GDB -batch -nx $V \
  -ex 'info functions motor_run_mstep' \
  -ex 'info functions ^atoi$' \
  -ex 'info line motor_run_mstep' \
  -ex 'info scope motor_mstep_work_handler' \
  -ex 'info scope get_motor_cycle_from_uboot' \
  -ex 'info line *0xc05d6144' \
  -ex 'info line *0xc133b98c' \
  -ex 'ptype motor_run_mstep' 2>&1 | head -60
echo ---- xrefs
${CROSS_COMPILE}objdump -d --no-show-raw-insn $V | grep -E '\s(bl|b)\s+[0-9a-f]+ <(android_motor_step_init|init_motor_step|motor_run_up_dn|motor_goto_step|motor_run_up_control|motor_run_dn_control|motor_limiter_status|motor_run_up_mstep|motor_run_dn_mstep|hi_drv_gpio_write_bit|delay_ms_func)>' | grep -v -E '^c05d[5-7]' | head -40
echo done
