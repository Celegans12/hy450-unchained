#!/system/bin/sh
# MPEG-4 Part 2 / H.263 in the video engine: live test on the HY450 (our Android 17, root). Nothing is written to
# any partition: the new cedrus module is swapped in at runtime and the rebuilt codec service + ffmpeg libraries
# in /data/local/tmp/mpeg4hw are bind-mounted over the files inside the ffmpeg codec APEX for this boot only.
#   m4-live.sh on [orig.ko]   swap cedrus to sunxi-cedrus-mpeg4.ko, bind-mount the userspace files, restart
#   m4-live.sh off [orig.ko]  undo the bind mounts and put the original cedrus back (default
#                             /vendor/lib/modules/sunxi-cedrus.ko); a reboot also undoes everything
#   m4-live.sh status
# The AV1 core (hantro) shares the VE clock/reset: it is unloaded first and reloaded from
# /data/local/tmp/vf-hantro.ko, as in the 0922/0923 module rounds.
D=/data/local/tmp/mpeg4hw
A=/apex/com.android.hardware.media.c2.ffmpeg
FILES="bin/hw/android.hardware.media.c2-service-ffmpeg lib64/libavcodec.so lib64/libavutil.so lib64/libffmpeg_utils.so"
HANTRO=/data/local/tmp/vf-hantro.ko

swap_module() {   # $1 = cedrus module to load
  setprop ctl.stop vendor.media.c2.ffmpeg
  sleep 1
  rmmod hantro_vpu 2>/dev/null
  rmmod sunxi_cedrus || { echo "rmmod sunxi_cedrus failed (still in use?)"; lsmod | grep -E "cedrus|hantro"; return 1; }
  insmod "$1" || { echo "insmod $1 failed"; return 1; }
  [ -f $HANTRO ] && insmod $HANTRO
  lsmod | grep -E "sunxi_cedrus|hantro"
  dmesg | grep -i -E "cedrus|hantro" | tail -5
}

bind_files() {
  for f in $FILES; do
    [ -f "$D/$(basename $f)" ] || { echo "missing $D/$(basename $f)"; return 1; }
  done
  for f in $FILES; do
    t=$A/$f
    while grep -q " $t " /proc/mounts; do umount -l "$t" || break; done
    label=$(ls -Z "$t" | awk '{print $1}')
    chcon "$label" "$D/$(basename $f)"
    chmod 755 "$D/$(basename $f)"
    mount -o bind "$D/$(basename $f)" "$t" && echo "bound $t ($label)"
  done
}

unbind_files() {
  for f in $FILES; do
    t=$A/$f
    while grep -q " $t " /proc/mounts; do umount -l "$t" && echo "unbound $t" || break; done
  done
}

case "$1" in
on)
  [ -n "$2" ] && echo "note: the original module is only used by 'off'"
  setprop ctl.stop vendor.media.c2.ffmpeg   # never bind over files a running service has mapped
  sleep 1
  bind_files || exit 1
  swap_module $D/sunxi-cedrus-mpeg4.ko || exit 1
  setprop ctl.start vendor.media.c2.ffmpeg
  sleep 2
  echo "codec service pid: $(pidof android.hardware.media.c2-service-ffmpeg)"
  ls /sys/module/sunxi_cedrus/parameters/
  ;;
off)
  setprop ctl.stop vendor.media.c2.ffmpeg
  sleep 1
  unbind_files
  swap_module ${2:-/vendor/lib/modules/sunxi-cedrus.ko}
  setprop ctl.start vendor.media.c2.ffmpeg
  sleep 2
  echo "codec service pid: $(pidof android.hardware.media.c2-service-ffmpeg)"
  ;;
status)
  grep " $A/" /proc/mounts | awk '{print $2}'
  echo "cedrus srcversion: $(cat /sys/module/sunxi_cedrus/srcversion 2>/dev/null)  mpeg4_rot_out=$(cat /sys/module/sunxi_cedrus/parameters/mpeg4_rot_out 2>/dev/null)"
  for p in v4l2.request v4l2.mpeg4 v4l2.mpeg4.qpel v4l2.mpeg4.gmc v4l2.mpeg4.interlaced zerocopy inflight; do
    echo "persist.vendor.ffmpeg_codec2.$p=$(getprop persist.vendor.ffmpeg_codec2.$p)"
  done
  echo "service pid: $(pidof android.hardware.media.c2-service-ffmpeg)"
  ;;
*)
  echo "usage: $0 on|off [orig.ko]|status"; exit 2 ;;
esac
