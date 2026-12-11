#!/system/bin/sh
# AV1 only: zero-copy vs copy hashes (plain, seek) and fast/paced performance, after the 0914 module swap.
Z=/data/local/tmp/zc; R=$Z/res-av1; mkdir -p $R
CB=$Z/codecbench; F=$Z/clips/av1_1080p.mp4
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }
for z in true false; do
  setprop persist.vendor.ffmpeg_codec2.zerocopy $z
  $CB $F check > $R/$z.check 2>&1
  $CB $F check 0 seek > $R/$z.seek 2>&1
done
for t in check seek; do
  echo "$t zerocopy[$(grep ^HASH $R/true.$t)] copy[$(grep ^HASH $R/false.$t)]"
  # compare the frames after the seek point only (frames before the flush depend on timing)
  sed -n '/^SEEK/,$p' $R/true.$t | grep ^FRAME | sed 's/^FRAME [0-9]* //' > $R/t.$t
  sed -n '/^SEEK/,$p' $R/false.$t | grep ^FRAME | sed 's/^FRAME [0-9]* //' > $R/f.$t
  [ "$t" = seek ] && { cmp -s $R/t.$t $R/f.$t && echo "  after seek: SAME ($(wc -l < $R/t.$t) frames)" || echo "  after seek: DIFFERENT"; }
done
for z in true false; do
  setprop persist.vendor.ffmpeg_codec2.zerocopy $z
  echo "== zerocopy=$z $($CB $F fast 2>&1 | grep RESULT | sed 's/.*mode=fast //')"
  a=$(head -n 1 /proc/stat); s1=$(svc)
  r=$($CB $F paced 2>&1 | grep RESULT)
  b=$(head -n 1 /proc/stat); s2=$(svc)
  late=$(echo "$r" | sed 's/.*\(late=[0-9]* max_late_ms=[0-9]*\).*/\1/')
  echo "$a $b" | awk -v s=$((s2-s1)) -v l="$late" -v t=$(cat /sys/class/thermal/thermal_zone0/temp) '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  PACED cpu=%.0f%% of 4 cores, codec svc=%.0f%% of 1 core, %s, temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t/1000}'
done
setprop persist.vendor.ffmpeg_codec2.zerocopy true
