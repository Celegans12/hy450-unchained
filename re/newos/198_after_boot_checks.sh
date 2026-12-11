#!/bin/bash
# After a FEL boot of our Android (2026-12-07): collect the CPU-idle and V8 (video plane) state in one go, from
# Windows (Git Bash, Windows adb). Output: device-audit/round-<time>/.
#   198_after_boot_checks.sh            idle check: kernel, cmdline, cpuidle states, temperatures, clocks,
#                                       display-driver V8 lines and registers
#   198_after_boot_checks.sh v8on       music volume 1, overlay planes on (live property, no restart) - then
#                                       play a video and run "v8regs"
#   198_after_boot_checks.sh v8regs     dump the video plane registers + V8 log lines while the video plays
#   198_after_boot_checks.sh gain 0x4c  set the chroma gain byte by hand (test knob; firmware owns it)
#   198_after_boot_checks.sh v8off      overlay planes off again (GPU composition)
# Writes nothing to partitions; v8on/gain/v8off are live settings that a reboot clears.
D=<projector-ip>:5555
A="adb -s $D"
adb connect $D >/dev/null 2>&1
O=/c/Users/user/projector/device-audit/round-$(date +%Y%m%d-%H%M)
mkdir -p $O
sh_root() { $A shell "su 0 sh -c '$1'"; }
AFBD=/sys/bus/platform/drivers/sun50i-h713-afbd/5600000.display
export MSYS_NO_PATHCONV=1

case "${1:-idle}" in
idle)
  {
    echo "== $(date)"; $A shell uname -a; $A shell cat /proc/cmdline
    echo "== boot_completed $($A shell getprop sys.boot_completed)"
    echo "== cpuidle (driver/governor, then per state: name usage time_us disable)"
    $A shell 'cat /sys/devices/system/cpu/cpuidle/current_driver /sys/devices/system/cpu/cpuidle/current_governor 2>&1'
    for c in 0 1 2 3; do
      for s in 0 1 2; do
        $A shell "d=/sys/devices/system/cpu/cpu$c/cpuidle/state$s; [ -d \$d ] && echo cpu$c state$s \$(cat \$d/name \$d/usage \$d/time \$d/disable)"
      done
    done
    echo "== temperatures"; $A shell 'for z in /sys/class/thermal/thermal_zone*; do echo $(cat $z/type) $(cat $z/temp); done'
    echo "== cpufreq"; $A shell 'cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq /sys/devices/system/cpu/cpufreq/policy0/scaling_governor; cat /sys/devices/system/cpu/cpufreq/policy0/stats/time_in_state 2>/dev/null'
    echo "== load"; $A shell 'cat /proc/loadavg; top -b -n 1 -m 8'
    echo "== display driver V8"; sh_root "dmesg | grep -E \"V8:|afbd\" | tail -20; cat $AFBD/video_regs 2>&1 | head -20"
  } 2>&1 | tee $O/idle.txt
  ;;
v8on)
  $A shell cmd audio set-volume 3 1
  sh_root 'setprop vendor.hwc.use_overlay_planes 1'
  echo "overlay planes on; play a video (YouTube), then: $0 v8regs"
  ;;
v8regs)
  {
    echo "== $(date)"; sh_root "cat $AFBD/video_regs; dmesg | grep V8: | tail -10"
    $A shell dumpsys SurfaceFlinger | grep -A20 -i "hwc layers" | head -30
  } 2>&1 | tee $O/v8regs.txt
  ;;
gain)
  sh_root "echo ${2:-0x4c} > $AFBD/chroma_gain; cat $AFBD/chroma_gain"
  ;;
v8off)
  sh_root 'setprop vendor.hwc.use_overlay_planes 0'
  ;;
esac
echo "saved in $O"
