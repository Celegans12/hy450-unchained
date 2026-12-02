ls -l /dev/block/mmcblk0boot0 /dev/block/mmcblk0boot1
echo "size(sectors): $(cat /sys/block/mmcblk0boot0/size) force_ro: $(cat /sys/block/mmcblk0boot0/force_ro)"
for p in mmcblk0boot0 mmcblk0boot1; do
  nz=$(dd if=/dev/block/$p bs=65536 count=64 2>/dev/null | tr -d '\000' | wc -c)
  magic=$(dd if=/dev/block/$p bs=1 skip=4 count=8 2>/dev/null)
  echo "$p: nonzero bytes in first 4MiB = $nz, bytes 4..12 = '$magic'"
done
