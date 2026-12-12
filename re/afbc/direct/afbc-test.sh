#!/system/bin/sh
# AFBC direct test round (HY450). Needs the AFBC cedrus module and codec service bound (afbc-live.sh on).
#   afbc-test.sh perf [clip...]    fast fps x3 + paced CPU, AFBC on/off, GPU consumer (CODECBENCH_PRIVATE=1)
#   afbc-test.sh check [clip...]   kernel check hashes of the AFBC path (sunxi_cedrus.afbc_check=1) vs the
#                                  linear path's codecbench FRAME hashes, compared as sorted sets
A=/data/local/tmp/afbc
CB=$A/codecbench
R=$A/res; mkdir -p $R
P=/sys/module/sunxi_cedrus/parameters
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }
orig=$(getprop persist.vendor.ffmpeg_codec2.afbc)
mode=$1; shift
clips=${*:-/data/local/tmp/clips/hevc_1080p30.mp4}

perf() {
  for a in true false; do
    setprop persist.vendor.ffmpeg_codec2.afbc $a
    echo "== afbc=$a"
    for f in $clips; do
      for i in 1 2 3; do
        r=$(CODECBENCH_PRIVATE=1 $CB $f fast 2>&1 | grep RESULT)
        echo "$(basename $f) FAST $(echo "$r" | sed 's/.*mode=fast //')"
      done
      a1=$(head -n 1 /proc/stat); s1=$(svc)
      r=$(CODECBENCH_PRIVATE=1 $CB $f paced 2>&1 | grep RESULT)
      b1=$(head -n 1 /proc/stat); s2=$(svc)
      late=$(echo "$r" | sed 's/.*\(late=[0-9]* max_late_ms=[0-9]*\).*/\1/')
      echo "$a1 $b1" | awk -v s=$((s2-s1)) -v l="$late" -v t=$(cat /sys/class/thermal/thermal_zone0/temp) '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  PACED cpu=%.1f%% of 4 cores, codec svc=%.1f%% of 1 core, %s, temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t/1000}'
    done
  done
}

check() {
  setprop persist.vendor.ffmpeg_codec2.afbc true
  echo 1 > $P/afbc_check
  for f in $clips; do
    b=$(basename $f)
    for t in plain seek; do
      extra=""; [ $t = seek ] && extra="0 seek"
      # linear reference (codecbench hashes in output order)
      setprop persist.vendor.ffmpeg_codec2.afbc false
      $CB $f check $extra 2>&1 | grep '^FRAME' | sed 's/.*hash=//' | sort > $R/$b.$t.lin
      # AFBC path: kernel hashes (decode order); a GPU consumer so the blocks can be AFBC
      setprop persist.vendor.ffmpeg_codec2.afbc true
      dmesg -c > /dev/null
      CODECBENCH_PRIVATE=1 $CB $f fast $extra > $R/$b.$t.out 2>&1
      dmesg | grep 'afbc-check: frame' | sed 's/.*hash //' | sort > $R/$b.$t.afbc
      n1=$(wc -l < $R/$b.$t.lin); n2=$(wc -l < $R/$b.$t.afbc)
      miss=$(comm -23 $R/$b.$t.lin $R/$b.$t.afbc | wc -l)
      extra_n=$(comm -13 $R/$b.$t.lin $R/$b.$t.afbc | wc -l)
      if [ $n1 -gt 0 ] && [ $miss -eq 0 ]; then v=ALL-LINEAR-FRAMES-FOUND; else v=MISSING; fi
      echo "$b $t: linear $n1 frames, afbc $n2 decoded; linear frames not in afbc: $miss, afbc-only (flushed before output): $extra_n -> $v"
      grep -E "RESULT" $R/$b.$t.out
    done
  done
  echo 0 > $P/afbc_check
}

case "$mode" in
perf) perf ;;
check) check ;;
*) echo "usage: $0 perf|check [clips]"; exit 2 ;;
esac
setprop persist.vendor.ffmpeg_codec2.afbc "${orig:-false}"
