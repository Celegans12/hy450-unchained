cd ~/ota-work/dt
sed -n 570,626p pkg_dtb1.dts
grep -n -i -E "fan|motor|wlan|wifi|bt_|bluetooth|xr829|aic|rtl|ssv|board|variant|project|hy4|magcubic" pkg_dtb1.dts | head -40
grep -n -A12 "ir_receiver {" pkg_dtb1.dts; grep -n -A30 "s_cir@7040000 {" pkg_dtb1.dts | head -40
grep -n -A3 -E "^\s*(soc|gpu|stk|cir|s_cir|thermal|cpu_thermal|gpu_thermal)[a-z_0-9]* = \"/" pkg_dtb1.dts | head -20
