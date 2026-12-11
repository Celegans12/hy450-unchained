#!/system/bin/sh
# Build 2d boot check on the device (root): cmdline, CPU idle in use, CPU max, VE version, display driver, props,
# temperatures, codec patches present. Read-only.
echo "== uptime: $(uptime)"
echo "== cmdline cpuidle: $(grep -o 'cpuidle[^ ]*' /proc/cmdline || echo none)"
echo "== cpuidle driver: $(cat /sys/devices/system/cpu/cpuidle/current_driver)"
for c in 0 1 2 3; do d=/sys/devices/system/cpu/cpu$c/cpuidle/state1; echo "  cpu$c $(cat $d/name) usage=$(cat $d/usage) time_s=$(( $(cat $d/time) / 1000000 )) disable=$(cat $d/disable)"; done
echo "== cpufreq max $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq) cur $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq)"
for z in /sys/class/thermal/thermal_zone*; do echo "  $(cat $z/type) $(cat $z/temp)"; done
echo "== dmesg"; dmesg | grep -E "VE version|V8:|sunxi-h713-afbd.*Initialized|psci|Oops|BUG|timed out" | tail -8
echo "== props"; for p in vendor.hwc.use_overlay_planes persist.vendor.ffmpeg_codec2.max_output persist.vendor.ffmpeg_codec2.inflight persist.vendor.ffmpeg_codec2.zerocopy ro.build.date; do echo "  $p=$(getprop $p)"; done
echo "== gain $(cat /sys/bus/platform/drivers/sun50i-h713-afbd/5600000.display/chroma_gain 2>/dev/null)"
echo "== load $(cat /proc/loadavg)"
