. <project>/mods/kernel/env.sh
NM=${CROSS_COMPILE}nm; M=~/ota-work/tree/july/vendor/lib/modules; B=~/ota-work/fanmod/vb/x/lib/modules
for f in $B/sunxi-ve.ko $B/google-ve.ko $M/hidtvreg_dev.ko $M/cpu_comm_dev.ko $M/demux_dev.ko $M/bufmem_dev.ko $M/mcu_comm_dev.ko $M/sunxi_dtmbip.ko; do
  [ -f $f ] || f=$(find ~/ota-work/tree/july ~/ota-work/fanmod -name $(basename $f) | head -1)
  echo "== $(basename $f)"; $NM $f | grep -iE ' [dDbBrR] .*(fops|file_op|misc|cdev|_dev$|class|device)' | head -12
done
echo "== vmlinux memremap/smc"; $NM ~/ota-work/apctv/vmx/vmlinux | grep -iE 'memremap_(fops|misc|cdev|dev)|smc_(fops|misc|cdev)' 
${CROSS_COMPILE}readelf -SW ~/ota-work/apctv/vmx/vmlinux | grep -E ' \.(data|rodata|bss) '
${CROSS_COMPILE}nm ~/ota-work/apctv/vmx/vmlinux | grep -E ' (_sdata|_edata|__start_rodata|__end_rodata|_etext|__init_begin)$'
