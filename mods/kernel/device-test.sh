#!/system/bin/sh
# Run ON THE PROJECTOR as root (adb push to /data/local/tmp, then: su -c sh /data/local/tmp/device-test.sh <step>)
# Nothing here writes partitions. A reboot undoes every step.
# Steps:
#   hello  - load the harmless kit test module, show its log line, unload it
#   fix    - load hy450fix.ko (audit mode), show its log and /proc/hy450fix
#   status - show /proc/hy450fix (the device-use log the limits will be based on)
D=/data/local/tmp
case "$1" in
hello)
  insmod $D/hello.ko && dmesg | grep 'hy450 kit test' | tail -2
  rmmod hello && dmesg | grep 'hy450 kit test' | tail -1
  ;;
fix)
  grep -q '^hy450fix ' /proc/modules && { echo "already loaded"; exit 0; }
  insmod $D/hy450fix.ko || exit 1
  dmesg | grep 'hy450fix:' | tail -20
  echo ---; cat /proc/hy450fix
  ;;
status)
  cat /proc/hy450fix
  ;;
fds)
  # read-only: which processes (uid, groups) hold the physical-memory devices open.
  # Decides whether lock_nodes (system:media / media:camera 0660) is safe.
  for p in /proc/[0-9]*; do
    l=$(ls -l $p/fd 2>/dev/null | grep -oE '/dev/(hidtvreg|sunxi_memremap|cpu_comm|demux|mcu_comm|cedar_dev|cedar_go|sunxi_smc|bufmem)' | sort -u | tr '\n' ' ')
    [ -n "$l" ] && echo "$(cat $p/comm) pid=${p#/proc/} $(grep -E '^(Uid|Groups)' $p/status | tr '\t\n' '  ') -> $l"
  done
  ls -l /dev/hidtvreg /dev/sunxi_memremap /dev/cpu_comm /dev/demux /dev/mcu_comm /dev/cedar_dev /dev/cedar_go /dev/sunxi_smc /dev/bufmem 2>&1
  ;;
mali)
  # one-off manual test of the r38p2 GPU driver: stops the UI, swaps the driver, restarts the UI.
  # A reboot always returns to the stock driver (unless /data/adb/hy450/mali_r38 exists).
  stop; sleep 3
  rmmod mali_kbase || { echo "stock driver busy"; start; exit 1; }
  if insmod $D/mali_kbase_r38.ko ${2:+gpu_mhz=$2}; then dmesg | grep -iE 'mali|sunxi gpu' | tail -15
  else echo "insmod failed, reloading stock"; insmod /vendor/lib/modules/mali_kbase.ko; fi
  start
  ;;
*) echo "usage: $0 hello|fix|status|fds|mali [MHz]" ;;
esac
