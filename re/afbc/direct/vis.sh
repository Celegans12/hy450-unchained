#!/system/bin/sh
# vis.sh [rounds]: alternate HEVC 1080p playback on screen: 10 s AFBC (video plane compressed), then 10 s linear NV12.
cd /data/local/tmp/afbc
n=${1:-3}
for i in $(seq 1 $n); do
  for a in true false; do
    setprop persist.vendor.ffmpeg_codec2.afbc $a
    log -t AFBCVIS "round $i afbc=$a"; echo "$(date +%T) round $i: $( [ $a = true ] && echo AFBC || echo LINEAR )"
    ./codec -v -T /data/local/tmp/clips/hevc_1080p30.mp4 > /dev/null 2>&1
  done
done
setprop persist.vendor.ffmpeg_codec2.afbc false
