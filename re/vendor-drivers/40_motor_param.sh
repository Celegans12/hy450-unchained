#!/bin/bash
# kernel_param entries of motor_control (name, ops, perm) + inlined-function lines
V=~/ota-work/apctv/vmx/vmlinux
args=()
for a in $(nm $V | grep -E '__param_(code_print|device_name)' | awk '{print $1}'); do
  args+=(-ex "p *(struct kernel_param *)0x$a")
done
gdb -q -batch -nx $V "${args[@]}" \
  -ex 'info line *0xc05d6144' -ex 'info line *0xc05d6130' -ex 'info line *0xc05d6108' \
  -ex 'info line *0xc133b9a4' -ex 'info line *0xc133b9cc' \
  -ex 'info scope *0xc05d6144' \
  -ex 'list motor_run_mstep' \
  -ex 'info address motor_run_mstep' 2>&1 | grep -v '^$'
