#!/system/bin/sh
# Build 2d decode benchmark (root): fast fps per clip + DCI 4K checks, temperature between runs. Read-only.
B=/data/local/tmp/codecbench; C=/data/local/tmp/clips
t() { echo "    temp $(( $(cat /sys/class/thermal/thermal_zone0/temp) / 1000 )) C"; }
for f in same_h264_1080p.mp4 h264_1080p30.mp4 vp9_1080p60.webm hevc_1080p30.mp4 same_hevc_2160p.mp4 av1_1080p30.mp4 vp8_1080p30.webm h264_dci4k_test.mp4 hevc_dci4k_test.mp4; do
  [ -f $C/$f ] || { echo "$f missing"; continue; }
  r=$($B $C/$f fast 10 2>&1 | grep RESULT)
  echo "$f: ${r#*decoder=}"
  t
  # let it cool if hot
  while [ $(cat /sys/class/thermal/thermal_zone0/temp) -gt 95000 ]; do sleep 5; done
done
echo "== DCI 4K output size and hashes"
for f in h264_dci4k_test.mp4 hevc_dci4k_test.mp4; do
  $B $C/$f check 3 2>&1 | grep -E "RESULT|HASH" | sed 's/^/  /'
done
dmesg | grep -i -E "cedrus.*(error|timed out)|iommu.*fault" | tail -3
