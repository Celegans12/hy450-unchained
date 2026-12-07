T=/data/local/tmp
up() { cut -d' ' -f1 /proc/uptime; }
dt() { awk "BEGIN{printf \"%.2f\", $2-$1}"; }
echo "date=$(date) $(uptime)"
echo "== boot (events log)"; logcat -b events -d | grep -E "boot_progress_(start|enable_screen)" | tail -2; echo "sys.boot_completed after: $(getprop ro.boottime.init) init; bootanim $(getprop ro.boottime.bootanim)"
echo "== memory"; grep -E "MemTotal|MemFree|MemAvailable|Cached|SwapTotal|CmaTotal|CmaFree" /proc/meminfo
echo "== temp start cpu=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/thermal/thermal_zone1/temp)"
echo "== CPU single core (sha256 of 256 MB zeros, same as stock ota-bench)"
for i in 1 2 3; do a=$(up); dd if=/dev/zero bs=1048576 count=256 2>/dev/null | sha256sum >/dev/null; b=$(up); echo "sha256 run$i: $(dt $a $b) s"; done
echo "== CPU 4 cores (4 x sha256 256 MB in parallel)"
for i in 1 2; do a=$(up); for j in 1 2 3 4; do (dd if=/dev/zero bs=1048576 count=256 2>/dev/null | sha256sum >/dev/null) & done; wait; b=$(up); echo "4x sha256 run$i: $(dt $a $b) s"; done
echo "   clocks during load were: $(cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq | tr '\n' ' ')"
echo "== memory churn (64 MB alloc/touch/free x 40)"
for i in 1 2 3; do $T/memchurn 64 40; done
echo "== memory copy (dd 2 GB /dev/zero -> /dev/null, 1 MB blocks)"
a=$(up); dd if=/dev/zero of=/dev/null bs=1048576 count=2048 2>/dev/null; b=$(up); echo "dd 2048 MB: $(dt $a $b) s"
echo "== storage read (system.img partition on the USB stick, 256 MB, cache dropped)"
sync; echo 3 > /proc/sys/vm/drop_caches; a=$(up); dd if=/dev/block/sda2 of=/dev/null bs=1048576 count=256 2>/dev/null; b=$(up); echo "read 256 MB: $(dt $a $b) s"
echo "== app cold start (TV Settings, am start -W)"
for i in 1 2 3; do am force-stop com.android.tv.settings; sleep 3; t=$(am start -W -n com.android.tv.settings/.MainSettings 2>/dev/null | grep TotalTime | awk '{print $2}'); echo "tv.settings run$i: ${t}ms"; sleep 3; done
input keyevent KEYCODE_HOME; sleep 2
echo "== temp end cpu=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/thermal/thermal_zone1/temp)"
echo "== memory after"; grep -E "MemFree|MemAvailable" /proc/meminfo
echo "== top memory users (PSS)"; dumpsys meminfo -s 2>/dev/null | sed -n '/Total PSS by process/,/Total PSS by OOM/p' | head -22
echo "== done $(uptime)"
