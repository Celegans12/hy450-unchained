D=~/ota-work/dt/sunxi.dts
awk '/^\t(fan|motor_ctr|prj343x|mipsloader|tvtop|panel|backlight|thermal-zones|ir|s_cir|gpu|keystone)[ @:{]/,/^\t};/' $D | head -400
grep -nE "^\t[a-zA-Z_0-9@-]+ \{|^\t\t[a-z_0-9@-]+: |compatible" $D | grep -iE "fan|motor|prj|mips|tv|panel|backlight|bl|led|lamp|thermal|cooling|ir|gpu|mali|dump|cpu_comm|mcu|hall|stk|gsensor|camera|dmic" | head -80
