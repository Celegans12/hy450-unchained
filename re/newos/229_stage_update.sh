#!/bin/bash
# One-shot update of the eMMC install from the PC (Git Bash + adb over Wi-Fi), 2026-12-12. No FEL round.
# Payload from 231 (images/update-<label>/). Updater: mods/mainline-hy450/usbhost/hy450update (in the new ramdisk).
#   229_stage_update.sh check  [label]   read-only: device, free space, try-once hook in boot.scr, GP4 clear, payload
#   229_stage_update.sh stage  [label]   copies files only (no partition write): .gz + UPDATE.SUMS to
#                                        /data/local/tmp/hy450-update, boot files to hy450_boot:/update, update.scr to
#                                        hy450_boot:/test/boot.scr; every file sha-checked on the device
#   229_stage_update.sh verify [label]   read-only: sha-checks the staged files again
#   229_stage_update.sh arm    [label]   THE WRITE (user's OK first): arms RTC GP4 "TEST" and reboots; the update boot
#                                        writes hy450_system + hy450_vendor and moves the boot files (~5 min, logo
#                                        stays on), then Android of the new build comes up
#   229_stage_update.sh result [label]   update-result.txt / update.log, kernel, boot time; removes the staged .gz
# Rollback of the boot files only: in Android, cd /mnt/vendor/hy450log; mv Image.prev Image (dtb, ramdisk.img too).
# Older system/vendor are not kept on the device: the previous build's images stay on the PC (FEL + 222 data).
export MSYS_NO_PATHCONV=1
MODE=${1:-check}; LABEL=${2:-build3}
D=${D:-<projector-ip>:5555}; P=<project>/images/update-$LABEL; PU=/c/Users/user/projector/images/update-$LABEL
BOOT=/mnt/vendor/hy450log; DS=/data/local/tmp/hy450-update
# boot.scr with the try-once hook (verified 2026-12-11/12)
SCR_TRY=4aecf7f7
a() { adb -s $D shell "$@" < /dev/null | tr -d '\r'; }   # </dev/null: else adb eats a while-read loop's input
die() { echo "FAIL $*"; exit 1; }
adb connect $D >/dev/null; adb -s $D root >/dev/null 2>&1; sleep 2; adb connect $D >/dev/null
[ "$(a getprop ro.product.device)" = hy450m ] || die "not our hy450m build: $(a getprop ro.product.device)"
[ -f $PU/UPDATE.SUMS ] || die "no payload $PU (run 231)"
(cd $PU && sha256sum -c --quiet SHA256SUMS) || die "payload SHA256SUMS mismatch on the PC"
case $MODE in
check)
  echo "device: $(a getprop ro.build.fingerprint) kernel $(a uname -r)"
  echo "payload kernel: $(cat $PU/KERNEL_RELEASE)"
  scr=$(a sha256sum $BOOT/boot.scr | cut -c1-8); [ "$scr" = $SCR_TRY ] && echo "OK   boot.scr has the try-once hook ($scr)" || die "boot.scr $scr is not $SCR_TRY"
  gp4=$(a "dd if=/sys/bus/nvmem/devices/nvmem0/nvmem bs=4 skip=4 count=1 2>/dev/null | od -An -tx1" | tr -d ' ')
  [ "$gp4" = 00000000 ] && echo "OK   RTC GP4 clear" || echo "NOTE RTC GP4 = $gp4"
  need=$(awk '$3 ~ /\.gz$/ {s+=$2} END {print int(s/1048576)+200}' $PU/UPDATE.SUMS)
  free=$(a df -k /data | awk 'NR==2 {print int($4/1024)}'); echo "data free $free MiB, need $need"; [ "$free" -gt "$need" ] || die "not enough space on /data"
  bneed=$(awk '$3 ~ /^boot\// {s+=$2} END {print int(s/1048576)+8}' $PU/UPDATE.SUMS)
  bfree=$(a df -k $BOOT | awk 'NR==2 {print int($4/1024)}'); echo "hy450_boot free $bfree MiB, need $bneed"; [ "$bfree" -gt "$bneed" ] || die "not enough space on hy450_boot"
  a "ls -la $BOOT $BOOT/update $BOOT/test 2>/dev/null | head -40"
  a "grep -E 'hy450_(system|vendor)' /proc/mounts"
  ;;
stage)
  a "mkdir -p $DS $BOOT/update $BOOT/test"
  for f in hy450_system.gz hy450_vendor.gz UPDATE.SUMS; do adb -s $D push $P/$f $DS/$f | tail -1; done
  for f in Image hy450.dtb ramdisk.img bootlogo.bmp; do adb -s $D push $P/$f $BOOT/update/$f | tail -1; done
  adb -s $D push $P/update.scr $BOOT/test/boot.scr | tail -1
  a sync
  ;;&
verify|stage)
  bad=0
  while read want bytes n; do
    case $n in *.raw) continue ;; boot/*) f=$BOOT/update/${n#boot/} ;; *) f=$DS/$n ;; esac
    got=$(a sha256sum $f | cut -c1-64); [ "$got" = "$want" ] && echo "OK   $n" || { echo "BAD  $n"; bad=1; }
  done < $PU/UPDATE.SUMS
  [ "$(a sha256sum $BOOT/test/boot.scr | cut -c1-64)" = "$(sha256sum < $PU/update.scr | cut -c1-64)" ] && echo "OK   test/boot.scr = update.scr" || { echo "BAD  test/boot.scr"; bad=1; }
  [ $bad = 0 ] && echo "staged; nothing written to any partition. Next: arm (with the user's OK)" || die "staging incomplete"
  ;;
arm)
  [ "$(a sha256sum $BOOT/test/boot.scr | cut -c1-64)" = "$(sha256sum < $PU/update.scr | cut -c1-64)" ] || die "test/boot.scr is not update.scr: stage first"
  a "rm -f $BOOT/hy450-log/update-result.txt; sync; printf '\x54\x53\x45\x54' | dd of=/sys/bus/nvmem/devices/nvmem0/nvmem bs=4 seek=4 count=1 conv=notrunc 2>/dev/null; sync; reboot"
  echo "armed and rebooting $(date +%T): the update takes a few minutes, then Android of the new build starts"
  ;;
result)
  a "cat $BOOT/hy450-log/update-result.txt; echo; cat $BOOT/hy450-log/update.log"
  echo "kernel $(a uname -r) (payload $(cat $PU/KERNEL_RELEASE)); $(a getprop ro.build.fingerprint)"
  a "logcat -b events -d | grep -oE 'boot_progress_enable_screen: [0-9]+'"
  a "grep -q ^DONE $BOOT/hy450-log/update-result.txt && rm -rf $DS && echo 'staged .gz removed'"
  ;;
*) die "mode: check | stage | verify | arm | result" ;;
esac
