#!/system/bin/sh
# Decoder-only bench (2026-12-11 gap work): each clip twice, waits for <85 C before each run. Arg: label.
B=/data/local/tmp/codecbench; C=/data/local/tmp/clips; O=/data/local/tmp/dec_$1.txt
tc() { echo $(( $(cat /sys/class/thermal/thermal_zone0/temp) / 1000 )); }
{ echo "== $1 $(date) cmdline: $(grep -o 'hy450.test=[a-z0-9]*' /proc/cmdline)"
grep -iE " ve| cedar|ve-|1c0e000|bus-ve|mod-ve" /sys/kernel/debug/clk/clk_summary 2>/dev/null | head -8
ls /sys/bus/platform/drivers/*/ 2>/dev/null | grep -iE "1c0d000|1c0e000" 
for f in same_h264_1080p.mp4 h264_1080p30.mp4 hevc_1080p30.mp4 same_hevc_2160p.mp4 vp8_1080p30.webm mpeg4_1080p30.mp4 vp9_1080p60.webm av1_1080p30.mp4; do
 for k in 1 2; do
  while [ $(cat /sys/class/thermal/thermal_zone0/temp) -gt 85000 ]; do sleep 3; done
  r=$($B $C/$f fast 10 2>&1 | grep RESULT); echo "$f #$k: ${r#*decoder=} (temp $(tc) C)"
 done; done; echo "== end"; } > $O 2>&1
