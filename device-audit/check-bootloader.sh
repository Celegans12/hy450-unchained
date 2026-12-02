ls -l /dev/block/mmcblk0
echo "uboot@0xC00000:   $(dd if=/dev/block/mmcblk0 bs=1048576 skip=12 count=2 2>/dev/null | strings | grep -m1 'U-Boot 2018')"
echo "uboot@0x1004000:  $(dd if=/dev/block/mmcblk0 bs=16384 skip=1025 count=80 2>/dev/null | strings | grep -m1 'U-Boot 2018')"
echo "boot0@0x2000 sha256:  $(dd if=/dev/block/mmcblk0 bs=8192 skip=1 count=4 2>/dev/null | sha256sum | cut -c1-16)"
echo "boot0@0x20000 sha256: $(dd if=/dev/block/mmcblk0 bs=32768 skip=4 count=1 2>/dev/null | sha256sum | cut -c1-16)"
