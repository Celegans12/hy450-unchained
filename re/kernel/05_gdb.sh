V=~/ota-work/apctv/vmx/vmlinux
cd ~/ota-work/kre
timeout 900 gdb -q -batch -nx \
 -ex "set pagination off" \
 -ex "ptype pwm_fan" \
 -ex "ptype /o struct pwm_fan_ctx" \
 -ex "info line bl_duty_read" \
 -ex "info scope bl_duty_read" \
 -ex "ptype prj_class_attrs" \
 -ex "print prj_class_attrs" \
 -ex "print sizeof(prj_class_attrs)/sizeof(prj_class_attrs[0])" \
 $V 2>&1 | tee gdb_prj.txt
cp gdb_prj.txt <project>/re/kernel/
