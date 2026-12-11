#!/bin/bash
# Step 1 rehearsal checks (2026-12-11): build 2e chain-loaded by stock's fastboot (chain-usb.img), Android from the
# stick. Read-only. Run from Git Bash on the PC:  bash re/newos/218_rehearsal_checks.sh [ip]   -> device-audit/rehearsal-2e-<time>.txt
IP=${1:-<projector-ip>}; A="adb -s $IP:5555"
O=/c/Users/user/projector/device-audit/rehearsal-2e-$(date +%H%M).txt
adb connect $IP:5555 >/dev/null
r() { echo "== $1"; $A shell "su 0 sh -c '$2'" 2>&1; }
{
echo "rehearsal 2e $(date)"
r cmdline 'cat /proc/cmdline'
r build 'getprop ro.build.date; getprop sys.boot_completed; uptime'
r preinit 'dmesg | grep -i hy450-preinit | head -20'
r firmware 'dmesg | grep -iE "psci|reserved mem|stock-|optee|bl31" | head -25'
r cpus 'cat /sys/devices/system/cpu/online; grep MemTotal /proc/meminfo; cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq'
r idle1 'for c in 0 1 2 3; do echo cpu$c $(cat /sys/devices/system/cpu/cpu$c/cpuidle/state*/usage 2>/dev/null | tr "\n" " "); done'
r temps 'for z in /sys/class/thermal/thermal_zone*; do echo $(cat $z/type) $(cat $z/temp); done'
r emmc 'ls /dev/block/by-name/ | tr "\n" " "; echo; grep -c mmcblk0p /proc/partitions'
r mounts 'mount | grep -E " /(system|vendor|data|metadata) |/dev/block/by-name" | head'
r display 'dmesg | grep -iE "afbd|V8 |panel VTotal|h713_disp|drm" | tail -15'
r hdmi 'getprop vendor.hwc.hdmi_ring; getprop persist.sys.hy450.hdmi.direct'
r audio_wifi 'dumpsys wifi | grep -m1 "Wi-Fi is"; ip -4 addr show wlan0 | grep inet'
r logs 'df -h /mnt/hy450_boot 2>/dev/null || df -h | grep -i boot; ls -la /mnt/hy450_boot 2>/dev/null | head'
r errors 'dmesg | grep -iE "error|fail|oops|bug:|panic" | grep -viE "firmware.*fail.*optional|bluetooth" | head -25'
sleep 60
r idle2_after60s 'for c in 0 1 2 3; do echo cpu$c $(cat /sys/devices/system/cpu/cpu$c/cpuidle/state*/usage 2>/dev/null | tr "\n" " "); done'
r temps2 'for z in /sys/class/thermal/thermal_zone*; do echo $(cat $z/type) $(cat $z/temp); done'
} > $O 2>&1
echo "saved $O"; cat $O
