#!/system/bin/sh
# MPEG-4 Part 2 / H.263 in the video engine: test round on the HY450 (root). Results in
# /data/local/tmp/mpeg4hw/res/<tag>. Nothing is written outside /data/local/tmp.
#   m4-test.sh check <tag> [clips]   frame hashes, engine vs software, plain + mid-stream flush/seek
#   m4-test.sh perf <tag> [clips]    fast fps engine vs software, paced CPU of the codec service
# Software = persist.vendor.ffmpeg_codec2.v4l2.mpeg4=false (read per decoder open, no restart needed).
# Opt-in features for the run: M4_QPEL=1 M4_GMC=1 M4_ILACE=1 m4-test.sh check <tag> <clip>
C=${CLIPS:-/data/local/tmp/clips}
Z=/data/local/tmp/mpeg4hw
CB=${CB:-/data/local/tmp/inflight/codecbench}
R=$Z/res/$2
mkdir -p $R
ALL="mpeg4_1080p30.mp4 m4_bf2_1080p.mp4 m4_mpegquant_resync_1080p.mp4 m4_resync_small_720p.mp4 xvid_bf2_1080p.mkv h263_4cif.3gp h263_cif_gob.3gp"
CLIPLIST=${3:-$ALL}
P=persist.vendor.ffmpeg_codec2.v4l2
setprop $P.mpeg4.qpel ${M4_QPEL:-0}
setprop $P.mpeg4.gmc ${M4_GMC:-0}
setprop $P.mpeg4.interlaced ${M4_ILACE:-0}
svc() { cat /proc/$(pidof android.hardware.media.c2-service-ffmpeg)/stat | awk '{print $14+$15}'; }
irqs() { grep -i cedrus /proc/interrupts | awk '{s=0; for(i=2;i<=5;i++) s+=$i; print s}'; }

mode() {  # hw | sw
  if [ "$1" = sw ]; then setprop $P.mpeg4 false; else setprop $P.mpeg4 true; fi
}

check() {
  logcat -c
  for b in $CLIPLIST; do
    [ -f $C/$b ] || { echo "$b missing"; continue; }
    for m in sw hw; do
      mode $m
      i0=$(irqs)
      $CB $C/$b check > $R/$b.$m.check 2>&1
      i1=$(irqs)
      # seek with frames in flight off: in-flight frames dropped at the flush would differ from software
      old=$(getprop persist.vendor.ffmpeg_codec2.inflight); setprop persist.vendor.ffmpeg_codec2.inflight 0
      $CB $C/$b check 0 seek > $R/$b.$m.seek 2>&1
      setprop persist.vendor.ffmpeg_codec2.inflight "$old"
      echo "$b $m irqs=$((i1-i0)) check: $(grep '^HASH' $R/$b.$m.check) frames=$(grep -c '^FRAME' $R/$b.$m.check)"
      echo "$b $m        seek:  $(grep '^HASH' $R/$b.$m.seek) frames=$(grep -c '^FRAME' $R/$b.$m.seek)"
    done
    for t in check seek; do
      a=$(grep '^HASH' $R/$b.sw.$t); h=$(grep '^HASH' $R/$b.hw.$t)
      [ -n "$a" ] && [ "$a" = "$h" ] && echo "  $b $t: IDENTICAL" || echo "  $b $t: DIFFERENT"
      # first differing frame
      grep '^FRAME' $R/$b.sw.$t > $R/$b.sw.$t.f; grep '^FRAME' $R/$b.hw.$t > $R/$b.hw.$t.f
      d=$(diff $R/$b.sw.$t.f $R/$b.hw.$t.f | grep '^[<>]' | head -2 | tr '\n' ' ')
      [ -n "$d" ] && echo "    first difference: $d"
    done
  done
  mode hw
  logcat -d -s HWACCEL C2FFMPEGVideoDecodeComponent ffmpeg 2>/dev/null | grep -i -E "mpeg-4|mpeg4|h263|video engine|hw = |v4l2|error" | tail -40 > $R/logcat.txt
  dmesg | grep -i -E "cedrus|iommu|timed out" | tail -30 > $R/dmesg.txt
  echo "logcat: $R/logcat.txt   dmesg: $R/dmesg.txt"
}

perf() {
  for b in $CLIPLIST; do
    [ -f $C/$b ] || { echo "$b missing"; continue; }
    for m in hw sw; do
      mode $m
      r=$($CB $C/$b fast 2>&1 | grep RESULT)
      echo "$b $m FAST $(echo "$r" | sed 's/.*decoder=//')"
    done
    mode hw
    a=$(head -n 1 /proc/stat); s1=$(svc)
    r=$($CB $C/$b paced 2>&1 | grep RESULT)
    b2=$(head -n 1 /proc/stat); s2=$(svc)
    late=$(echo "$r" | sed 's/.*\(frames=[0-9]*\).*\(late=[0-9]* max_late_ms=[0-9]*\).*/\1 \2/')
    echo "$a $b2" | awk -v s=$((s2-s1)) -v l="$late" -v t=$(cat /sys/class/thermal/thermal_zone0/temp) '{t1=0;for(i=2;i<=8;i++)t1+=$i; t2=0;for(i=13;i<=19;i++)t2+=$i; busy=(t2-t1)-($16-$5); printf "  hw PACED cpu=%.0f%% of 4 cores, codec svc=%.0f%% of 1 core, %s, temp=%d C\n", 100*busy/(t2-t1), 400*s/(t2-t1), l, t/1000}'
  done
}

case "$1" in
check) check ;;
perf) perf ;;
*) echo "usage: $0 check|perf <tag> [clips]"; exit 2 ;;
esac
setprop $P.mpeg4 true
