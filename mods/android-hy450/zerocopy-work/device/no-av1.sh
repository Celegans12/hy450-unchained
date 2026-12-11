#!/system/bin/sh
# Session-only: hide c2.ffmpeg.av1.decoder(.secure) from the codec list so YouTube picks VP9 (until AV1 is
# zero-copy). Bind mount over /vendor/etc/media_codecs_ffmpeg_c2.xml; "off" or a reboot undoes it.
X=/vendor/etc/media_codecs_ffmpeg_c2.xml
T=/data/local/tmp/zc/media_codecs_ffmpeg_c2.noav1.xml
case "$1" in
on)
  grep -q " $X " /proc/mounts && umount $X
  awk '/<MediaCodec name="c2.ffmpeg.av1.decoder/{skip=1} !skip{print} /<\/MediaCodec>/{if(skip){skip=0}}' $X > $T
  chcon $(ls -Z $X | awk '{print $1}') $T; chmod 644 $T
  mount -o bind $T $X && echo "AV1 hidden: $(grep -c av1.decoder $X) av1 entries left"
  ;;
off)
  grep -q " $X " /proc/mounts && umount $X && echo "AV1 back: $(grep -c 'name="c2.ffmpeg.av1' $X) entries"
  ;;
esac
# codec lists are cached by mediaserver and by apps
stop media; start media
am force-stop com.google.android.youtube.tv
