echo "== uptime/load"; uptime
echo "== memory"; grep -E 'MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree|CmaTotal|CmaFree' /proc/meminfo
echo "== zram/swap"; cat /proc/swaps; ls /sys/block | grep -E 'zram'; cat /sys/block/zram0/disksize /sys/block/zram0/comp_algorithm 2>/dev/null
echo "== lmkd props"; getprop | grep -iE 'lmk|low_ram|ro.config.per_app_memcg|dalvik.vm.heap|ro.sys.fw|max_starting_bg|zram' | head -30
echo "== cpu"; cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors /sys/devices/system/cpu/cpu0/cpufreq/scaling_min_freq /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_frequencies 2>/dev/null
echo "== thermal"; for z in /sys/class/thermal/thermal_zone*; do echo "$(cat $z/type 2>/dev/null) $(cat $z/temp 2>/dev/null)"; done
echo "== gpu"; ls /sys/class/misc/mali0/device 2>/dev/null | head; cat /sys/class/misc/mali0/device/dvfs_governor /sys/class/misc/mali0/device/available_frequencies /sys/devices/platform/gpu*/devfreq/*/cur_freq 2>/dev/null
echo "== io scheduler"; cat /sys/block/mmcblk0/queue/scheduler /sys/block/mmcblk0/queue/read_ahead_kb
echo "== animation scales"; settings get global window_animation_scale; settings get global transition_animation_scale; settings get global animator_duration_scale
echo "== top memory users (PSS)"; dumpsys meminfo -s 2>/dev/null | sed -n '/Total PSS by process/,/Total PSS by OOM/p' | head -28
echo "== running 3rd-party/vendor services"; dumpsys activity services | grep -oE 'ServiceRecord\{[^ ]+ [^ ]+ [a-z0-9._]+/' | awk '{print $3}' | sort | uniq -c | sort -rn | head -25
echo "== boot time"; getprop ro.boottime.init; getprop sys.boot_completed; cat /proc/uptime
echo "== display modes"; dumpsys display | grep -E 'mode [0-9]|supportedModes|mDefaultModeId|fps=' | head -8
echo "== media codecs (hw decoders)"; dumpsys media.player 2>/dev/null | head -3; grep -oE 'name="[^"]+"' /vendor/etc/media_codecs.xml | head -30
echo "== widevine"; ls /vendor/lib/mediadrm 2>/dev/null; getprop | grep -i widevine | head -5
