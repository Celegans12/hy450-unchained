#!/system/bin/sh
# Read-only: SID efuse words used by cpufreq (chipid +0x00, bin +0x30) and THS calibration (+0x2c), via nvmem.
for n in /sys/bus/nvmem/devices/*; do echo "$n $(cat $n/name 2>/dev/null)"; done
N=$(ls -d /sys/bus/nvmem/devices/*sid* 2>/dev/null | head -1)
[ -n "$N" ] && od -A x -t x4 -N 64 $N/nvmem
echo "== cpufreq"; cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies
dmesg | grep -iE "cpufreq|opp|ths|thermal" | head -10
