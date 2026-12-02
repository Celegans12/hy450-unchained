#!/system/bin/sh
# Read-only: SELinux mode and what would be denied if it were enforcing.
echo "getenforce=$(getenforce) ro.boot.selinux=$(getprop ro.boot.selinux) uptime=$(cut -d' ' -f1 /proc/uptime)"
echo "permissive=1 denials in dmesg: $(dmesg | grep -c 'permissive=1')"
echo "== by source domain (scontext) -> target type:class"
dmesg | grep 'avc: denied' | sed -E 's/.*scontext=u:r:([^:]+):s0.*tcontext=u:object_r:([^:]+):s0.*tclass=([a-z_]+).*/\1 -> \2:\3/' | sort | uniq -c | sort -rn | head -40
echo "== logcat avc (since boot)"
logcat -d -b all 2>/dev/null | grep 'avc: denied' | sed -E 's/.*scontext=u:r:([^:]+):s0.*tcontext=u:object_r:([^:]+):s0.*tclass=([a-z_]+).*/\1 -> \2:\3/' | sort | uniq -c | sort -rn | head -40
echo "== permissive domains in policy (should be none on user builds)"
ls /sys/fs/selinux/ 2>/dev/null | head -3
echo "temp=$(cat /sys/class/thermal/thermal_zone0/temp) screensave=$(getprop htc.screensave.running)"
