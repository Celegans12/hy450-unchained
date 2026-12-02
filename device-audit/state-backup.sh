#!/system/bin/sh
# Read-only dump of the partitions that changed since the 30 Nov backup + module config.
# Output: /data/local/tmp/bk/ (pulled to the PC, then deleted).
O=/data/local/tmp/bk; rm -rf $O; mkdir -p $O; B=/dev/block/by-name
for p in boot_a boot_b vendor_boot_a vendor_boot_b dtbo_a dtbo_b vbmeta_a vbmeta_b env_a env_b \
         Reserve0_a Reserve0_b bootloader_a bootloader_b misc media_data; do
  [ -e $B/$p ] && dd if=$B/$p of=$O/$p.img bs=1048576 2>/dev/null
done
tar -czf $O/data_adb.tgz -C /data/adb hy450 modules/hy450_hardening 2>/dev/null
tar -czf $O/data_vendor_hy450.tgz -C /data/vendor hy450 tvconfig 2>/dev/null
getprop > $O/getprop.txt; cat /proc/cmdline > $O/cmdline.txt; uname -a > $O/uname.txt
(cd $O && sha256sum *.img *.tgz *.txt > SHA256SUMS)
chmod -R a+r $O; du -sh $O; cat $O/SHA256SUMS
