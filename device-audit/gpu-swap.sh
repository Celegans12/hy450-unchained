#!/system/bin/sh
# One-off live swap: stock Mali r20p0 -> our r38p2 (mods/kernel/out/mali_kbase_r38.ko, default 700 MHz).
# Nothing persistent: a reboot always loads the stock driver again (no mali_r38 flag is set).
# Safety net: if SurfaceFlinger/UI is not back within 60 s, or the new driver logs GPU faults,
# the device reboots itself (= stock driver). Log: /data/local/tmp/gpu-swap.log
LOG=/data/local/tmp/gpu-swap.log
L() { echo "$(cut -d' ' -f1 /proc/uptime) $*" >> $LOG; }
: > $LOG
K=/data/local/tmp/mali_kbase_r38.ko
[ -f $K ] || { L "missing $K"; exit 1; }
L "stock: $(grep mali_kbase /proc/modules)"
stop                                   # zygote + surfaceflinger (all apps)
setprop ctl.stop vendor.hwcomposer-2-2
for i in $(seq 1 20); do
  n=$(awk '$1=="mali_kbase"{print $3}' /proc/modules)
  [ "$n" = "0" ] && break; sleep 1
done
L "refcount after stop: $(awk '$1=="mali_kbase"{print $3}' /proc/modules)"
if ! rmmod mali_kbase; then
  L "rmmod failed (still in use) - restarting stock UI"
  setprop ctl.start vendor.hwcomposer-2-2; start; exit 1
fi
B=$(dmesg | wc -l)                     # only kernel messages after this point count as faults
if insmod $K; then
  L "r38p2 loaded: $(cat /sys/module/mali_kbase/version 2>/dev/null)"
else
  L "insmod r38p2 FAILED - reloading stock"
  insmod /vendor/lib/modules/mali_kbase.ko
fi
dmesg | grep -iE "mali|sunxi gpu" | tail -12 >> $LOG
sleep 1
setprop ctl.start vendor.hwcomposer-2-2
start
ok=0
for i in $(seq 1 60); do
  sleep 1
  if [ "$(getprop init.svc.surfaceflinger)" = "running" ] && [ "$(getprop sys.boot_completed)" = "1" ] \
     && pidof com.htc.magcubicos >/dev/null 2>&1; then ok=1; break; fi
done
sleep 5
faults=$(dmesg | tail -n +$((B + 1)) | grep -ciE "mali.*(fault|hang|reset|timeout|error)|gpu.*fault")
L "ui_up=$ok after ${i}s, sf=$(getprop init.svc.surfaceflinger) composer=$(getprop init.svc.vendor.hwcomposer-2-2) faults=$faults"
dmesg | grep -iE "mali|sunxi gpu" | tail -8 >> $LOG
L "gles: $(dumpsys SurfaceFlinger 2>/dev/null | grep -m1 -i 'GLES:')"
if [ "$ok" != "1" ] || [ "$faults" -gt 0 ]; then
  L "SAFETY NET: rebooting to the stock driver"; sync; sleep 2; reboot
fi
L "done"
