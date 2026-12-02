#!/system/bin/sh
# v3 pending measurements (2026-12-02). Run as root. Read-only, except an 8 s CPU load
# (busy loops) to see the CPU frequency/voltage under load. Never touches bl_duty,
# fan2power, gpios, CameraGpio or the motor nodes.
s() { echo; echo "===== $*"; }

s "0. build / uptime / cmdline"
getprop ro.build.display.id; uptime; cat /proc/cmdline

s "1. Wi-Fi chip (SDIO id: c8a1:0182 = AIC8800D80)"
for d in /sys/bus/sdio/devices/*; do echo "$d vendor=$(cat $d/vendor 2>/dev/null) device=$(cat $d/device 2>/dev/null) class=$(cat $d/class 2>/dev/null)"; done
grep -iE "aic|8800" /proc/modules
dmesg | grep -iE "aic|8800d80|8800dc|chip_id|chip id" | head -20
ls /vendor/etc/firmware/ | grep -i 8800 | head -30
cat /sys/class/addr_mgt/summary 2>/dev/null

s "2. CPU: regulators, OPPs, voltage under load"
for r in /sys/class/regulator/regulator.*; do echo "$(basename $r) name=$(cat $r/name 2>/dev/null) uV=$(cat $r/microvolts 2>/dev/null) min=$(cat $r/min_microvolts 2>/dev/null) max=$(cat $r/max_microvolts 2>/dev/null) users=$(cat $r/num_users 2>/dev/null)"; done
P=/sys/devices/system/cpu/cpufreq/policy0
for f in scaling_governor scaling_available_frequencies scaling_min_freq scaling_max_freq scaling_cur_freq cpuinfo_cur_freq; do echo "$f=$(cat $P/$f 2>/dev/null)"; done
cat $P/stats/time_in_state 2>/dev/null
ls /sys/kernel/debug/opp 2>/dev/null | head
for d in /sys/kernel/debug/opp/cpu0/*; do [ -d "$d" ] && echo "$(basename $d) uV=$(cat $d/supply-0/u_volt_target 2>/dev/null)"; done 2>/dev/null | head -20
VREG=""
for r in /sys/class/regulator/regulator.*; do case "$(cat $r/name 2>/dev/null)" in *cpu*|*CPU*) VREG=$r;; esac; done
echo "cpu regulator: $VREG"
echo "idle: freq=$(cat $P/scaling_cur_freq) uV=$(cat $VREG/microvolts 2>/dev/null) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
for i in 1 2 3 4; do timeout 8 sh -c 'while :; do :; done' & done
for t in 1 2 3 4 5 6 7; do sleep 1; echo "load t=$t: freq=$(cat $P/scaling_cur_freq) uV=$(cat $VREG/microvolts 2>/dev/null) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"; done
wait
echo "after: freq=$(cat $P/scaling_cur_freq) uV=$(cat $VREG/microvolts 2>/dev/null) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"

s "3. GPU (stock driver): clock, version, debug dump"
grep mali_kbase /proc/modules
cat /sys/module/mali_kbase/version 2>/dev/null; cat /sys/module/mali_kbase/srcversion 2>/dev/null
G=$(ls -d /sys/class/misc/mali0/device 2>/dev/null)
for f in gpuinfo power_policy core_mask dvfs_period pm_poweroff; do echo "$f: $(cat $G/$f 2>/dev/null | tr '\n' ' ')"; done
ls $G 2>/dev/null | tr '\n' ' '; echo
cat /sys/kernel/debug/sunxi_gpu/dump 2>/dev/null
grep -iE "gpu|mali" /sys/kernel/debug/clk/clk_summary 2>/dev/null
ls /sys/kernel/debug/opp/ 2>/dev/null | tr '\n' ' '; echo
for d in /sys/kernel/debug/opp/*1800000*/* ; do [ -d "$d" ] && echo "$(basename $d) $(cat $d/rate_hz 2>/dev/null) uV=$(cat $d/supply-0/u_volt_target 2>/dev/null) avail=$(cat $d/available 2>/dev/null)"; done 2>/dev/null
dmesg | grep -iE "mali|sunxi gpu|\[.*mv-.*mhz\]" | head -20
echo "SID chipid/bin:"; cat /sys/class/sunxi_info/sys_info 2>/dev/null | head -20

s "4. Video engine / other clocks"
grep -iE "ve|pll_gpu|pll_ve|cpu" /sys/kernel/debug/clk/clk_summary 2>/dev/null | head -30

s "5. Thermal"
for z in /sys/class/thermal/thermal_zone*; do echo "$(basename $z) $(cat $z/type) temp=$(cat $z/temp) policy=$(cat $z/policy 2>/dev/null)"; for t in 0 1 2; do [ -f $z/trip_point_${t}_temp ] && echo "   trip$t=$(cat $z/trip_point_${t}_temp) $(cat $z/trip_point_${t}_type)"; done; done
for c in /sys/class/thermal/cooling_device*; do echo "$(basename $c) $(cat $c/type) cur=$(cat $c/cur_state) max=$(cat $c/max_state)"; done

s "6. Who holds the physical-memory devices (decides lock_nodes)"
for p in /proc/[0-9]*; do
  l=$(ls -l $p/fd 2>/dev/null | grep -oE '/dev/(hidtvreg|sunxi_memremap|cpu_comm|demux|mcu_comm|cedar_dev|cedar_go|sunxi_smc|bufmem|mali0|mipsloader|ge2d)' | sort -u | tr '\n' ' ')
  [ -n "$l" ] && echo "$(cat $p/comm) pid=${p#/proc/} ctx=$(cat $p/attr/current 2>/dev/null) $(grep -E '^(Uid|Groups)' $p/status | tr '\t\n' '  ') -> $l"
done
ls -lZ /dev/hidtvreg /dev/sunxi_memremap /dev/cpu_comm /dev/demux /dev/mcu_comm /dev/cedar_dev /dev/cedar_go /dev/sunxi_smc /dev/bufmem /dev/mali0 2>&1

s "7. Screen-off screensaver, keystone, power key, lamp"
for k in persist.screenoff.enable persist.dozing.enable htc.screensave.running persist.sys.power_package persist.sys.power_class persist.sys.screentimeout; do echo "$k=[$(getprop $k)]"; done
getprop | grep -iE "keystone|tpry"
echo "screensaver: enabled=$(settings get secure screensaver_enabled) components=$(settings get secure screensaver_components) timeout=$(settings get system screen_off_timeout)"
echo "lamp (backlight/tv): $(cat /sys/class/backlight/tv/brightness 2>/dev/null) max=$(cat /sys/class/backlight/tv/max_brightness 2>/dev/null) actual=$(cat /sys/class/backlight/tv/actual_brightness 2>/dev/null)"
ls -l /sys/class/backlight/ 2>/dev/null

s "8. Memory / load"
cat /proc/meminfo | head -8; cat /proc/loadavg

s "9. Magisk modules / hardening state"
ls /data/adb/modules/; cat /data/adb/modules/*/module.prop 2>/dev/null | grep -E "^(id|version)="
ls -la /data/adb/hy450 2>/dev/null
iptables -S INPUT | head; iptables -S | grep -c HY450
stat -c '%a %n' /dev/block/mmcblk0
getprop init.svc.qw; getprop init.svc.dbgserver; getprop hotack.adb.root
pm list packages -d | grep -E "hyk_test|softwinner.update|toofifi"
dumpsys package org.hy450.guard | grep -E "versionName|enabled=" | head -3
echo "== end"
