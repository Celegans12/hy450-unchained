ls -l /dev/block/mmcblk0 /dev/block/mmcblk0p5 /dev/block/mmcblk0p9
for l in /dev/block/by-name/*; do
  n=${l##*/}; t=$(readlink $l); p=${t##*/}
  [ "$p" = mmcblk0 ] && continue
  echo "$n $p $(cat /sys/block/mmcblk0/$p/start) $(cat /sys/block/mmcblk0/$p/size)"
done
