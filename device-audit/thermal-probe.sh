echo "== thermal zones"; for z in /sys/class/thermal/thermal_zone*; do echo "$(basename $z): $(cat $z/type 2>/dev/null) temp=$(cat $z/temp 2>/dev/null) policy=$(cat $z/policy 2>/dev/null)"; for t in $z/trip_point_*_temp; do [ -f "$t" ] && echo "   $(basename $t)=$(cat $t) type=$(cat ${t%_temp}_type 2>/dev/null)"; done; done
echo "== cooling devices"; for c in /sys/class/thermal/cooling_device*; do echo "$(basename $c): $(cat $c/type) cur=$(cat $c/cur_state) max=$(cat $c/max_state)"; done
echo "== hwmon"; for h in /sys/class/hwmon/hwmon*; do echo "$(basename $h): $(cat $h/name 2>/dev/null) $(ls $h | tr '\n' ' ')"; done
echo "== pwm"; ls /sys/class/pwm/ 2>/dev/null; for p in /sys/class/pwm/pwmchip*; do echo "$p npwm=$(cat $p/npwm 2>/dev/null)"; ls $p; done
echo "== fan-ish platform devices"; ls /sys/devices/platform 2>/dev/null | grep -iE 'fan|pwm|motor|cool|prj|led'
echo "== fan/led props"; getprop | grep -iE 'fan|eco|bright|led_power|tpry|prj' | head -20
echo "== cpu freq now"; cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null | tr '\n' ' '; echo; cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq 2>/dev/null
