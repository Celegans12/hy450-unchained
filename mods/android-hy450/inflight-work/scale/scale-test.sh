#!/system/bin/sh
# Scale-down round (root). Per clip: check twice (scaled, default), check once full size (max_output=0),
# fast + paced in both settings, frame 100 dumped in both. Waits while the CPU is above 97 C.
C=/data/local/tmp/clips
Z=/data/local/tmp/inflight
CB=$Z/codecbench
R=$Z/res/scale
mkdir -p $R
CLIPS=${1:-"same_hevc_2160p.mp4 hevc_2160p30.mp4 h264_2160p_test.mp4 h264_dci4k_test.mp4 hevc_1440p_test.mp4"}
cool() { t=$(cat /sys/class/thermal/thermal_zone0/temp); while [ $t -gt 97000 ]; do sleep 10; t=$(cat /sys/class/thermal/thermal_zone0/temp); done; echo $((t/1000)); }
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }
for b in $CLIPS; do
  for m in 1920x1080 0; do
    setprop persist.vendor.ffmpeg_codec2.max_output $m
    n=1; [ $m = 0 ] || n=2
    for i in $(seq 1 $n); do
      $CB $C/$b check > $R/$b.$m.check$i 2>&1
      echo "$b max=$m check$i $(grep '^HASH' $R/$b.$m.check$i) $(grep -m1 '^RESULT' $R/$b.$m.check$i | sed 's/.*decoder=//')"
    done
    CODECBENCH_DUMP=100:$R/$b.$m.f100.yuv $CB $C/$b fast 4 | grep DUMP
    t=$(cool); r=$($CB $C/$b fast 2>&1 | grep RESULT)
    echo "$b max=$m FAST $(echo "$r" | sed 's/.*mode=fast //') temp=$t"
    t=$(cool); a=$(head -n 1 /proc/stat); s1=$(svc)
    r=$($CB $C/$b paced 2>&1 | grep RESULT)
    b2=$(head -n 1 /proc/stat); s2=$(svc)
    echo "$a $b2" | awk -v s=$((s2-s1)) -v l="$(echo "$r" | sed 's/.*mode=paced //')" -v t=$t '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  PACED cpu=%.0f%% of 4 cores, codec svc=%.0f%% of 1 core, %s, start temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t}'
  done
done
setprop persist.vendor.ffmpeg_codec2.max_output ''
