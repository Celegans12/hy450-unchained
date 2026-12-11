#!/system/bin/sh
# Frames-in-flight live test on the HY450 (our Android 17, root over ADB). Nothing is written to any partition:
# the rebuilt codec service binary and ffmpeg libraries in /data/local/tmp/inflight are bind-mounted over the
# files inside the ffmpeg codec APEX for this boot only.
#   if-live.sh on      bind-mount + restart the codec service
#   if-live.sh off     undo the bind mounts + restart (a reboot also undoes everything)
#   if-live.sh status  what is mounted, the switch, the service pid
A=/apex/com.android.hardware.media.c2.ffmpeg
D=/data/local/tmp/inflight
FILES="bin/hw/android.hardware.media.c2-service-ffmpeg lib64/libavcodec.so lib64/libavutil.so lib64/libffmpeg_utils.so"

restart_service() {
  p=$(pidof android.hardware.media.c2-service-ffmpeg)
  [ -n "$p" ] && kill "$p"
  # init restarts the HAL; media clients reconnect on the next codec open
  for i in 1 2 3 4 5 6 7 8 9 10; do
    sleep 1
    n=$(pidof android.hardware.media.c2-service-ffmpeg)
    [ -n "$n" ] && [ "$n" != "$p" ] && break
  done
  echo "codec service pid: ${n:-none} (was ${p:-none})"
}

case "$1" in
on)
  for f in $FILES; do
    [ -f "$D/$(basename $f)" ] || { echo "missing $D/$(basename $f)"; exit 1; }
  done
  for f in $FILES; do
    t=$A/$f
    while grep -q " $t " /proc/mounts; do umount -l "$t" || break; done
    label=$(ls -Z "$t" | awk '{print $1}')
    chcon "$label" "$D/$(basename $f)"
    chmod 755 "$D/$(basename $f)"
    mount -o bind "$D/$(basename $f)" "$t" && echo "bound $t ($label)"
  done
  restart_service
  ;;
off)
  for f in $FILES; do
    t=$A/$f
    while grep -q " $t " /proc/mounts; do umount -l "$t" && echo "unbound $t" || break; done
  done
  restart_service
  ;;
status)
  grep " $A/" /proc/mounts | awk '{print $2}'
  echo "persist.vendor.ffmpeg_codec2.zerocopy=$(getprop persist.vendor.ffmpeg_codec2.zerocopy) (empty = on)"
  echo "persist.vendor.ffmpeg_codec2.v4l2.request=$(getprop persist.vendor.ffmpeg_codec2.v4l2.request)"
  echo "persist.vendor.ffmpeg_codec2.inflight=$(getprop persist.vendor.ffmpeg_codec2.inflight) (empty = 2)"
  echo "service pid: $(pidof android.hardware.media.c2-service-ffmpeg)"
  ;;
*)
  echo "usage: $0 on|off|status"; exit 2 ;;
esac
