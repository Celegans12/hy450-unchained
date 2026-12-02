#!/system/bin/sh
echo "service: $(service check softwinner.systemmix)  init: $(getprop init.svc.systemmix)  pid: [$(pidof systemmixservice)]"
cat /system/bin/systemmixservice | tail -1
logcat -d -s HY450Hardening:* | grep -E "applied|screensaver" | tail -3
logcat -b crash -d | tail -3
echo "slot=$(getprop ro.boot.slot_suffix) oem=$(grep ' /oem ' /proc/mounts | cut -d' ' -f4 | cut -d, -f1) mali=$(cat /sys/module/mali_kbase/version | cut -d' ' -f1) fix=$(head -1 /proc/hy450fix)"
ps -A | grep -c "ss_cool\|sleep 3" ; pgrep -f "service.sh" | head -2
