#!/system/bin/sh
# Frames-in-flight test round on the HY450 (root). Results in /data/local/tmp/inflight/res/<tag>.
#   if-test.sh check <tag>   frame hashes of every clip, plain + mid-stream flush/seek (bit-exactness)
#   if-test.sh perf <tag>    fast fps + paced (late frames, codec service CPU) of the benchmark clips
# Volume stays as it is (no audio). Nothing is written outside /data/local/tmp.
C=/data/local/tmp/clips
Z=/data/local/tmp/inflight
CB=/data/local/tmp/inflight/codecbench
R=$Z/res/$2
mkdir -p $R
CHECK="h264_1080p30.mp4 same_h264_1080p.mp4 hevc_1080p30.mp4 hevc_2160p30.mp4 vp9_1080p30.webm vp8_1080p30.webm mpeg2_1080p30.ts av1_1080p30.mp4 h264_reschange.ts vp9_reschange.webm"
PERF="same_h264_1080p.mp4 h264_1080p30.mp4 same_hevc_2160p.mp4 vp9_1080p60.webm hevc_1080p30.mp4 vp8_1080p30.webm av1_1080p30.mp4 mpeg2_1080p30.ts"
[ -n "$3" ] && { CHECK="$3"; PERF="$3"; }
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }

check() {
  for b in $CHECK; do
    [ -f $C/$b ] || { echo "$b missing"; continue; }
    $CB $C/$b check > $R/$b.check 2>&1
    $CB $C/$b check 0 seek > $R/$b.seek 2>&1
    for t in check seek; do
      echo "$b $t $(grep '^HASH' $R/$b.$t) frames=$(grep -c '^FRAME' $R/$b.$t) $(grep '^RESULT' $R/$b.$t | sed 's/.*decoder=\([^ ]*\).*/\1/')"
    done
  done
}

perf() {
  for b in $PERF; do
    r=$($CB $C/$b fast 2>&1 | grep RESULT)
    echo "$b FAST $(echo "$r" | sed 's/.*decoder=//')"
    a=$(head -n 1 /proc/stat); s1=$(svc)
    r=$($CB $C/$b paced 2>&1 | grep RESULT)
    b2=$(head -n 1 /proc/stat); s2=$(svc)
    late=$(echo "$r" | sed 's/.*\(frames=[0-9]*\).*\(late=[0-9]* max_late_ms=[0-9]*\).*/\1 \2/')
    echo "$a $b2" | awk -v s=$((s2-s1)) -v l="$late" -v t=$(cat /sys/class/thermal/thermal_zone0/temp) '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  PACED cpu=%.0f%% of 4 cores, codec svc=%.0f%% of 1 core, %s, temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t/1000}'
  done
}

case "$1" in
check) check ;;
perf) perf ;;
*) echo "usage: $0 check|perf <tag>"; exit 2 ;;
esac
