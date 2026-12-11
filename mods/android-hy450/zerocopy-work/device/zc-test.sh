#!/system/bin/sh
# V2 zero-copy test round on the HY450 (after zc-live.sh on). Writes results to /data/local/tmp/zc/res.
#   zc-test.sh check   bit-exactness: every clip, zero-copy vs copy path, plain + seek/flush (frame hashes)
#   zc-test.sh perf    fast fps + paced CPU (total of 4 cores, codec service % of one core), both paths
#   zc-test.sh all     both
# Leaves persist.vendor.ffmpeg_codec2.zerocopy as it found it.
cd /data/local/tmp
Z=/data/local/tmp/zc
R=$Z/res
mkdir -p $R
CB=$Z/codecbench
chmod 755 $CB
orig=$(getprop persist.vendor.ffmpeg_codec2.zerocopy)
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }

check() {
  for f in $Z/clips/*; do
    b=$(basename $f)
    for z in true false; do
      setprop persist.vendor.ffmpeg_codec2.zerocopy $z
      $CB $f check > $R/$b.$z.check 2>&1
      $CB $f check 0 seek > $R/$b.$z.seek 2>&1
    done
    for t in check seek; do
      a=$(grep '^HASH' $R/$b.true.$t); c=$(grep '^HASH' $R/$b.false.$t)
      dec=$(grep '^RESULT' $R/$b.true.$t | sed 's/.*decoder=\([^ ]*\).*/\1/')
      if [ -n "$a" ] && [ "$a" = "$c" ]; then v=SAME; else v=DIFFERENT; fi
      echo "$b $t $dec zerocopy[$a] copy[$c] -> $v"
      if [ "$v" = DIFFERENT ]; then
        grep '^FRAME' $R/$b.true.$t > $R/$b.t; grep '^FRAME' $R/$b.false.$t > $R/$b.f
        echo "   first differing frame: $(diff $R/$b.t $R/$b.f | grep '^<' | head -n 1)"
      fi
    done
  done
}

perf() {
  for z in true false; do
    setprop persist.vendor.ffmpeg_codec2.zerocopy $z
    echo "== zerocopy=$z"
    for f in $Z/clips/*1080p* $Z/clips/*2160p*; do
      r=$($CB $f fast 2>&1 | grep RESULT)
      echo "$(basename $f) FAST $(echo "$r" | sed 's/.*decoder=//')"
      case "$r" in *CONFIGURE_FAILED*|*NONE*|"") continue;; esac
      a=$(head -n 1 /proc/stat); s1=$(svc)
      r=$($CB $f paced 2>&1 | grep RESULT)
      b=$(head -n 1 /proc/stat); s2=$(svc)
      late=$(echo "$r" | sed 's/.*\(late=[0-9]* max_late_ms=[0-9]*\).*/\1/')
      echo "$a $b" | awk -v s=$((s2-s1)) -v l="$late" -v t=$(cat /sys/class/thermal/thermal_zone0/temp) '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  PACED cpu=%.0f%% of 4 cores, codec svc=%.0f%% of 1 core, %s, temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t/1000}'
    done
  done
}

case "$1" in
check) check ;;
perf) perf ;;
all) check; perf ;;
*) echo "usage: $0 check|perf|all"; exit 2 ;;
esac
if [ -n "$orig" ]; then setprop persist.vendor.ffmpeg_codec2.zerocopy "$orig"; else setprop persist.vendor.ffmpeg_codec2.zerocopy true; fi
