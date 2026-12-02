cd ~/ota-work/kre
V=~/ota-work/apctv/vmx/vmlinux
D=~/ota-work/dt/sunxi.dts
gdb -q -batch -nx -ex "print *(struct device_attribute*)0xc1468360" -ex "print *(struct device_attribute*)0xc1468370" -ex "print *(struct device_attribute*)0xc1468380" -ex "info symbol 0xc1468360" -ex "info line *0xc0597eb4" -ex "print sensor_type" -ex "print sensor_angle" -ex "print sensor_offset" -ex "print sensor_report" -ex "info line sensor_type_show" -ex "print *(struct device_attribute*)0xc146b8ac" -ex "print *(struct device_attribute*)0xc146b8bc" -ex "info symbol 0xc146b8ac" $V 2>&1
echo "== cpu opps"; awk '/cpu-opp-table \{/,/^\t\};/' $D | grep -E "opp@|opp-microvolt = " 
echo "== gpu opps"; awk '/gpu-opp-table \{/,/^\t\};/' $D | grep -E "opp@|opp-microvolt|opp-hz"
echo "== cpu idle states"; awk '/idle-states/,/^\t\t\};/' $D | head -30
grep -n "dynamic-power-coefficient\|capacity-dmips\|#cooling-cells" $D | head
