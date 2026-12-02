W=~/ota-work; mkdir -p $W/kre/se; cd $W/kre/se
for f in vendor_file_contexts vendor_sepolicy.cil plat_pub_versioned.cil vendor_genfs_contexts; do debugfs -R "dump /etc/selinux/$f $f" $W/apctv/lp/vendor_a.img 2>/dev/null; done
debugfs -R "ls /etc/selinux" $W/apctv/lp/vendor_a.img 2>/dev/null
ls -la
echo "== file_contexts for risky devs"
grep -E "sunxi_memremap|hidtvreg|cpu_comm|mcu_comm|sunxi_smc|mmcblk0|i2c|mipsloader|sunxi_mem|ion|ump|motor|dtmbip|demux|cedar|pa_dev|gps|ttyUSB|tee|ace_dev|sunxi_drm_heap|ge2d|decd|trid" vendor_file_contexts
echo "== genfscon"
grep -E "genfscon" vendor_sepolicy.cil | grep -iE "prj|fan|motor|stk|input|leds|prj343x|mipsloader|thermal|devfreq|cpufreq|platform" | head -60
