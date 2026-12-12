#!/bin/bash
# One test boot through the try-once hook (2026-12-12): boottest.sh <label> "<extra cmdline>" [ramdisk-test]
# Builds test/boot.scr appending the args, arms RTC GP4, reboots, waits, prints boot_progress_enable_screen.
export MSYS_NO_PATHCONV=1
L=$1; ARGS=$2; RD=${3:-ramdisk.img}
D=<projector-ip>:5555; Q=<project>/device-audit/emmc-install-20261211/route-b/quiet-gate/test
wsl -u user -e bash -c "cat > $Q/test-$L.cmd <<EOT
echo \"HY450 TEST $L\"
setenv bootargs \"\\\${bootargs} hy450.test=$L $ARGS\"
ext4load mmc 1:1 0x40080000 Image && ext4load mmc 1:1 0x4FA00000 hy450.dtb && ext4load mmc 1:1 0x4FF00000 $RD && booti 0x40080000 0x4FF00000:\\\${filesize} 0x4FA00000
echo \"HY450 TEST $L: load or booti failed, normal boot\"
EOT
~/build/h713/mainline/build/uboot-hy450-emmc/tools/mkimage -A arm64 -T script -C none -n $L -d $Q/test-$L.cmd $Q/test-$L.scr >/dev/null"
adb -s $D root >/dev/null 2>&1; sleep 2; adb connect $D >/dev/null
adb -s $D push <project>/device-audit/emmc-install-20261211/route-b/quiet-gate/test/test-$L.scr /mnt/vendor/hy450log/test/boot.scr >/dev/null
adb -s $D shell 'sync; printf "\x54\x53\x45\x54" | dd of=/sys/bus/nvmem/devices/nvmem0/nvmem bs=4 seek=4 count=1 conv=notrunc 2>/dev/null; sync; reboot'
sleep 30
for i in $(seq 1 40); do adb connect $D 2>&1 | grep -q "connected to" && [ "$(adb -s $D shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 4; done
adb -s $D root >/dev/null 2>&1; sleep 3; adb connect $D >/dev/null
adb -s $D shell "echo \"$L \$(grep -o 'hy450.test=[a-z0-9]*' /proc/cmdline) ra=\$(cat /sys/block/mmcblk0/queue/read_ahead_kb) gov=\$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_governor) \$(logcat -b events -d | grep -oE 'boot_progress_(start|system_run|ams_ready|enable_screen): [0-9]+' | tr '\n' ' ')\"; for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do echo schedutil > \$g; done; echo 128 > /sys/block/mmcblk0/queue/read_ahead_kb; for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_min_freq; do echo 480000 > \$g; done; cat /sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq" | tee -a <project>/device-audit/perf-20261211/gaps/boottests.txt
