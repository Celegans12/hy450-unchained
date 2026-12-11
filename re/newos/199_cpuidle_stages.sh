#!/bin/bash
# CPU idle, one core at a time (2026-12-07). Needs a boot with CPUIDLE=1 EXTRA=dt_idle_states.start_off=1
# (the powerdown state cpu-sleep-0 comes up disabled on every core). Enables it on cpu3, cpu2, cpu1, cpu0 in turn,
# 60 s each, and records after every step whether the core entered and LEFT the state (usage rising, adb alive).
# Each step is appended to the PC-side log before the next one starts, so a hang shows the last step reached.
# Live settings only: a reboot clears them. Git Bash + Windows adb.
export MSYS_NO_PATHCONV=1
D=<projector-ip>:5555; A="adb -s $D"
adb connect $D >/dev/null 2>&1
L=/c/Users/user/projector/device-audit/cpuidle-stages-$(date +%Y%m%d-%H%M).txt
log() { echo "$*" | tee -a $L; }
snap() {
  for c in 0 1 2 3; do
    log "  cpu$c $($A shell "cd /sys/devices/system/cpu/cpu$c/cpuidle/state1 2>/dev/null && echo \$(cat name) usage=\$(cat usage) time_us=\$(cat time) disable=\$(cat disable) above=\$(cat above) below=\$(cat below)" | tr -d '\r')"
  done
  log "  temp $($A shell cat /sys/class/thermal/thermal_zone0/temp | tr -d '\r')  load $($A shell cat /proc/loadavg | tr -d '\r')"
}
log "== $(date) $($A shell cat /proc/cmdline | tr -d '\r' | grep -o 'dt_idle_states[^ ]*\|cpuidle[^ ]*')"
log "driver: $($A shell cat /sys/devices/system/cpu/cpuidle/current_driver | tr -d '\r') governor: $($A shell cat /sys/devices/system/cpu/cpuidle/current_governor_ro 2>/dev/null | tr -d '\r')"
log "-- start (all disabled)"; snap
for c in ${CPUS:-3 2 1 0}; do
  log "-- $(date +%T) enabling cpu-sleep-0 on cpu$c"
  $A shell "su 0 sh -c 'echo 0 > /sys/devices/system/cpu/cpu$c/cpuidle/state1/disable'"
  for t in 15 30 45 60; do
    sleep 15
    if ! timeout 10 $A shell true 2>/dev/null; then log "   $(date +%T) adb lost ${t}s after enabling cpu$c"; exit 1; fi
  done
  log "   after 60 s:"; snap
  $A shell "su 0 dmesg | tail -5" | tr -d '\r' | sed 's/^/   dmesg: /' | tee -a $L
done
log "== all done $(date +%T): state left enabled on: ${CPUS:-3 2 1 0}"
