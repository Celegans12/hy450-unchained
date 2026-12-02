# Hash each partition region straight from the whole-disk device (world-readable)
for l in /dev/block/by-name/*; do
  n=${l##*/}; t=$(readlink $l); p=${t##*/}
  case "$n" in mmcblk0|UDISK|userdata) continue;; esac
  s=$(cat /sys/block/mmcblk0/$p/start); c=$(cat /sys/block/mmcblk0/$p/size)
  h=$(dd if=/dev/block/mmcblk0 bs=512 skip=$s count=$c 2>/dev/null | sha256sum | cut -d' ' -f1)
  echo "$h  $n"
done
