cd ~/ota-work/tree
O=<project>/re/febjuly/out
{
echo "=== props"
for f in system/system/build.prop system/system/system_ext/build.prop system/system/etc/prop.default vendor/build.prop vendor/default.prop vendor/odm/etc/build.prop product/build.prop; do
  echo "--- $f"; diff <(grep -v '^#' old/$f | sort) <(grep -v '^#' july/$f | sort)
done
echo "=== sepolicy files"
for p in system vendor; do grep -i 'selinux\|sepolicy' old.$p.sha | while read h n; do jh=$(grep -F "  $n" july.$p.sha | cut -d' ' -f1); [ "$h" = "$jh" ] && echo "same $p $n" || echo "DIFF $p $n"; done; done
echo "=== rc and sh diffs"
for f in system/system/etc/init/hw/init.rc system/system/etc/init/init.wireless.property.rc system/system/bin/replace_file.sh system/system/bin/cp_oem_config.sh vendor/etc/init/init.gpu.property.rc vendor/etc/init/init.wireless.property.rc vendor/ueventd.rc; do
  echo "--- $f"; diff old/$f july/$f
done
} > $O/props_rc.diff 2>&1
wc -l $O/props_rc.diff
