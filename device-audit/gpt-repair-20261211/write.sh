# Runs INSIDE the RAM test (sent line by line by tools/ramtest_shell.py). Restores the GPT from the backup:
# LBA 0-1 and LBA 61472735-61472767 only. Files were uploaded to /tmp and sha256-checked by tools/ramtest_put.py.
# Aborts unless the eMMC is the expected disk (size + disk GUID) and both files have the planned hashes.
[ "$(cat /sys/block/mmcblk0/size)" = 61472768 ] || { echo ABORT size; exit; }
[ "$(sha256sum /tmp/h.bin | cut -c1-64)" = fb80e27ae94df36138e441c3c0f4ecbc73558367a276a7f389a349885ac1dd05 ] || { echo ABORT head file; exit; }
[ "$(sha256sum /tmp/t.bin | cut -c1-64)" = a959e886b841840c79db3471fecf91024c17a373131ed5b66a42906c53e070b3 ] || { echo ABORT tail file; exit; }
[ "$(dd if=/dev/mmcblk0 bs=1 skip=568 count=16 2>/dev/null | od -An -tx1 | tr -d ' \n')" = "$(dd if=/tmp/h.bin bs=1 skip=568 count=16 2>/dev/null | od -An -tx1 | tr -d ' \n')" ] || { echo ABORT disk guid; exit; }
blockdev --setrw /dev/mmcblk0
dd if=/tmp/h.bin of=/dev/mmcblk0 bs=512 seek=0 count=2 conv=fsync,notrunc 2>&1 | tail -1
dd if=/tmp/t.bin of=/dev/mmcblk0 bs=512 seek=61472735 count=33 conv=fsync,notrunc 2>&1 | tail -1
sync
blockdev --setro /dev/mmcblk0
echo 3 > /proc/sys/vm/drop_caches
echo RB_HEAD $(dd if=/dev/mmcblk0 bs=512 count=2 iflag=direct 2>/dev/null | sha256sum | cut -c1-64)
echo RB_TAIL $(dd if=/dev/mmcblk0 bs=512 skip=61472735 count=33 iflag=direct 2>/dev/null | sha256sum | cut -c1-64)
blockdev --rereadpt /dev/mmcblk0
grep -c 'mmcblk0p' /proc/partitions
