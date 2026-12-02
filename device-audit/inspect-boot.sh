echo "== cmdline"; cat /proc/cmdline | tr ' ' '\n' | grep -iE 'verified|trustchain|vbmeta|slot|selinux|secure|lock|force_normal|skip_initramfs|init='
echo "== header versions (offset 40) and magic"
for p in boot_a boot_b vendor_boot_a vendor_boot_b; do
  t=$(readlink /dev/block/by-name/$p); s=$(cat /sys/block/mmcblk0/${t##*/}/start)
  magic=$(dd if=/dev/block/mmcblk0 bs=512 skip=$s count=1 2>/dev/null | head -c 8)
  ver=$(dd if=/dev/block/mmcblk0 bs=512 skip=$s count=1 2>/dev/null | od -An -tu4 -j40 -N4 | tr -d ' ')
  nz=$(dd if=/dev/block/mmcblk0 bs=512 skip=$s count=2048 2>/dev/null | tr -d '\000' | wc -c)
  echo "$p magic=[$magic] header_version=$ver nonzero_bytes_in_first_1MiB=$nz"
done
echo "== boot_a v3/v4 header: kernel_size ramdisk_size"
t=$(readlink /dev/block/by-name/boot_a); s=$(cat /sys/block/mmcblk0/${t##*/}/start)
dd if=/dev/block/mmcblk0 bs=512 skip=$s count=1 2>/dev/null | od -An -tu4 -j8 -N8
echo "== slot / bootctl"; getprop ro.boot.slot_suffix; bootctl get-current-slot 2>&1; bootctl get-suffix 1 2>&1
echo "== hotack pkgs"; pm list packages | grep -i hotack || echo none
