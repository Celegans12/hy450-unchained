V=~/ota-work/apctv/vmx/vmlinux
cd ~/ota-work/kre
grep -E "^c153fc(d|e|f)" nm.txt 2>/dev/null || arm-linux-gnueabi-nm -n $V | grep -E "^c153fc[c-f]|^c153fd"
timeout 900 gdb -q -batch -nx \
 -ex "set pagination off" \
 -ex "ptype /o struct pwm_fan_data" \
 -ex "ptype /o struct bl_desc" \
 -ex "ptype /o struct fan_desc" \
 -ex "info symbol 0xc153fce4" \
 -ex "info line *0xc05d86f0" \
 -ex "x/s 0xc1116922" -ex "x/s 0xc116343a" \
 -ex "info functions bl_update_status" \
 -ex "print motor_back_step_attr" -ex "print motor_ctrl_attr" -ex "print motor_limit_attr" -ex "print motor_ctrl_no_limit_attr" -ex "print motor_ctrl_time_attr" -ex "print motor_cycle_attr" -ex "print motor_step_num_attr" -ex "print motor_step_delay_attr" \
 -ex "print motor_cycle" -ex "print motor_step_delay" -ex "print motor_type" -ex "print step_motor_type" -ex "print motor_phase_udelay" \
 -ex "print class_attr_mipsloader_panelparam" -ex "print class_attr_mipsloader_info" \
 -ex "print mipsloader_ops" -ex "print mipsloader_device" \
 -ex "print stk_attribute_accel" -ex "ptype stk_attribute_accel" \
 $V 2>&1 | tee gdb_2.txt
cp gdb_2.txt <project>/re/kernel/
