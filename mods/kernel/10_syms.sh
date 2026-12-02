. <project>/mods/kernel/env.sh
NM=${CROSS_COMPILE}nm
for d in ~/ota-work/fanmod/vb/x/lib/modules ~/ota-work/tree/july/vendor/lib/modules; do ls $d; done | sort -u | tr '\n' ' '; echo
for f in $(find ~/ota-work/fanmod/vb/x/lib/modules ~/ota-work/tree/july/vendor/lib/modules -name '*.ko'); do
  m=$($NM $f 2>/dev/null | grep -iE ' t .*(mmap|ioctl)' | awk '{print $3}' | tr '\n' ' ')
  [ -n "$m" ] && echo "$(basename $f): $m"
done
echo "== vmlinux prj/pwm_fan + memremap"
$NM ~/ota-work/apctv/vmx/vmlinux | grep -E ' (bl_duty|bl_id|fan_id|speedlevel|report_bl_id|report_id|bl_nums|num_pwms|bls|bld|pd|fans|prj_class|bl_update_status|duty)' | head -40
$NM ~/ota-work/apctv/vmx/vmlinux | grep -iE 'memremap_(mmap|ioctl)|sunxi_memremap|sunxi_smc_(ioctl|mmap)' | head
