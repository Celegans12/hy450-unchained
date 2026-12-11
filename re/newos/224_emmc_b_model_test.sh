#!/bin/bash
# Rehearsal of route B (222 device script + 222 CGI) against a sparse MODEL of this eMMC, 2026-12-11, with the
# projector's own ARM busybox (qemu binfmt) as the only tool set and a local http server. Run in WSL as root.
# Model: first 36 MiB from backup/ (secure storage, tuning, packages = the keep area), boot0 copy A = July boot0,
# backup-20261202 partitions at their stock offsets, stock GPT. Phases: check, backup via the CGI + backup-sha,
# gpt refused before rawboot, rawboot, gpt, data (small partitions only: emulated gunzip is slow; system/userdata
# use the same code path, verified natively in step 0), refusals, restore, and the model compared with its start.
set -uo pipefail
R=<project>; K=$R/backup-20261202; BB=/root/bb; W=~/build/h713/emmc-b/www-test
M=~/build/h713/emmc-b/model.img; PL=~/build/h713/emmc-b/payload; G=$R/device-audit/emmc-install-20261211
FAILS=0; bad() { echo "!!!! $*"; FAILS=$((FAILS+1)); }
rm -f $M; truncate -s 31474057216 $M
dd if=$R/backup/emmc-head-2713MiB.img of=$M bs=1M count=36 conv=notrunc status=none
dd if=$R/re/bootloader/work/fw/boot0_sdcard.fex of=$M bs=1024 seek=8 conv=notrunc status=none
for e in bootloader_a:73728 bootloader_b:139264 env_a:204800 env_b:205312 boot_a:205824 boot_b:336896 \
         vendor_boot_a:467968 vendor_boot_b:533504 misc:4793344 vbmeta_a:4826112 vbmeta_b:4826368 \
         dtbo_a:4924416 dtbo_b:4928512 media_data:4932608 Reserve0_a:5489664 Reserve0_b:5522432; do
  dd if=$K/${e%%:*}.img of=$M bs=512 seek=${e##*:} conv=notrunc status=none
done
dd if=$G/stock-tail-lba61472735-61472767.bin of=$M bs=512 seek=61472735 conv=notrunc status=none
START_HEAD=$(dd if=$M bs=524288 count=5425 status=none | sha256sum | cut -c1-64)
START_TAIL=$(dd if=$M bs=512 skip=61472734 count=34 status=none | sha256sum | cut -c1-64)
L=$(losetup -fP --show $M); echo "model on $L"
cp $R/re/newos/222_emmc_install_b.sh /tmp/inst.sh; cp $R/re/newos/222_emmcread.cgi /tmp/emmcread; sed -i 's/\r$//' /tmp/inst.sh /tmp/emmcread
run() { env -i PATH=$BB DISK=$L URL=http://127.0.0.1:8002 ${KEEPV:+KEEP=$KEEPV} ${ONLY:+ONLY="$ONLY"} $BB/sh /tmp/inst.sh "$@"; }
# web root as 223 serves it
rm -rf $W; mkdir -p $W/backup
for f in hy450_boot hy450_system hy450_vendor hy450_metadata hy450_userdata; do ln -s $PL/$f.gz $PL/$f.info $W/; cat $PL/$f.info; done > $W/MANIFEST
ln -s $PL/spl.bin $PL/u-boot.itb $W/; cp $G/route-b/gpt-*.bin $W/
(cd $W && python3 -m http.server 8002 --bind 127.0.0.1 >/tmp/model-b-http.log 2>&1) & HP=$!
trap 'kill $HP 2>/dev/null; losetup -d $L 2>/dev/null' EXIT; sleep 1

echo "######## check"; run check | tee /tmp/c1.txt
KEEPV=$(grep '^KEEP' /tmp/c1.txt | cut -d' ' -f2)
grep -q "GPT  stock" /tmp/c1.txt && grep -q "SPL  vendor-july" /tmp/c1.txt && grep -q "ITB  zero" /tmp/c1.txt || bad "initial state"

echo "######## backup through the CGI (as the PC pulls it) + backup-sha"
env -i PATH=$BB DISK=$L QUERY_STRING="bs=524288&skip=0&count=5425" $BB/sh /tmp/emmcread > /tmp/cgi-head.out
env -i PATH=$BB DISK=$L QUERY_STRING="bs=512&skip=61472734&count=34" $BB/sh /tmp/emmcread > /tmp/cgi-tail.out
# the CGI's whole answer first, then the check: with pipefail, `| head -1` made the pipeline fail on SIGPIPE although
# the answer was right (2026-12-11)
cgi=$(env -i PATH=$BB DISK=$L QUERY_STRING="bs=512&skip=0&count=1;reboot" $BB/sh /tmp/emmcread 2>/dev/null | sed -n 1p)
[ "${cgi%$'\r'}" = "Status: 400 Bad Request" ] && echo "CGI refuses non-numeric input" || bad "CGI accepted junk"
# strip the CGI header (two lines) like the http server does
sed -n '1,2p' /tmp/cgi-head.out | od -c | head -2
tail -c +$(( $(head -2 /tmp/cgi-head.out | wc -c) + 1 )) /tmp/cgi-head.out > $W/backup/head.bin
tail -c +$(( $(head -2 /tmp/cgi-tail.out | wc -c) + 1 )) /tmp/cgi-tail.out > $W/backup/tail.bin
ls -la $W/backup
run backup-sha | tee /tmp/bs.txt
HS=$(grep ^HEAD /tmp/bs.txt | cut -d' ' -f2); TS=$(grep ^TAIL /tmp/bs.txt | cut -d' ' -f2)
[ "$(sha256sum < $W/backup/head.bin | cut -c1-64)" = "$HS" ] && [ "$HS" = "$START_HEAD" ] && echo "backup head: CGI download = device sha = model start" || bad "backup head mismatch"
[ "$(sha256sum < $W/backup/tail.bin | cut -c1-64)" = "$TS" ] && [ "$TS" = "$START_TAIL" ] && echo "backup tail: CGI download = device sha = model start" || bad "backup tail mismatch"
printf '%s head\n%s tail\n' $HS $TS > $W/backup/BACKUP.SUMS

echo "######## gpt before rawboot (must refuse)"; run gpt && bad "gpt ran before rawboot" || echo "refused as intended"
echo "######## rawboot"; run rawboot || bad rawboot
echo "######## rawboot again (idempotent)"; run rawboot || bad "rawboot rerun"
echo "######## gpt"; run gpt | tee /tmp/g.txt || bad gpt
grep -q "PARTS 5 " /tmp/g.txt || bad "partition count after gpt"
echo "######## data (boot, vendor, metadata)"; ONLY="hy450_boot hy450_vendor hy450_metadata" run data || bad data
for n in 1 3 4; do e2fsck -fn ${L}p$n 2>&1 | tail -1; done
echo "######## check after install"; run check | tee /tmp/c2.txt
grep -q "GPT  routeb" /tmp/c2.txt && grep -q "SPL  ours" /tmp/c2.txt && grep -q "ITB  ours" /tmp/c2.txt && grep -q "KEEP $KEEPV" /tmp/c2.txt || bad "state after install"
echo "######## boot partition content as U-Boot will read it"
mkdir -p /tmp/mb; mount -o ro ${L}p1 /tmp/mb && { ls /tmp/mb | tr '\n' ' '; echo; head -c 72 /tmp/mb/boot.scr | od -c | head -2; umount /tmp/mb; }

echo "######## restore"; run restore | tee /tmp/r.txt || bad restore
NOW_HEAD=$(dd if=$M bs=524288 count=5425 status=none | sha256sum | cut -c1-64); NOW_TAIL=$(dd if=$M bs=512 skip=61472734 count=34 status=none | sha256sum | cut -c1-64)
[ "$NOW_HEAD" = "$START_HEAD" ] && [ "$NOW_TAIL" = "$START_TAIL" ] && echo "MODEL BACK TO ITS START STATE (head + tail)" || bad "model differs from its start after restore"
run check | grep -E "GPT|SPL|ITB"

echo "######## refusals"
# the installer leaves the disk read-only after restore: writable first, then tamper (fixed 2026-12-11; the earlier
# order made the tamper writes fail and the refusal tests ran on an untouched model)
blockdev --setrw $L; printf '\x11' | dd of=$L bs=1 seek=568 conv=notrunc status=none
run rawboot && bad "rawboot on a foreign GUID" || echo "foreign disk GUID: refused"
dd if=$G/stock-lba0-15.bin of=$L bs=512 count=16 conv=notrunc status=none   # GUID back
dd if=$R/device-audit/gpt-repair-20261211/current-lba0-33.bin of=$L bs=512 count=16 conv=notrunc status=none   # this morning's damaged GPT
run rawboot && bad "rawboot on the damaged GPT" || echo "damaged GPT: rawboot refused"
run gpt && bad "gpt on the damaged GPT" || echo "damaged GPT: gpt refused"
dd if=$G/stock-lba0-15.bin of=$L bs=512 count=16 conv=notrunc status=none
printf 'X' | dd of=$L bs=1 seek=$((2048 * 512 + 100)) conv=notrunc status=none
run rawboot && bad "rawboot over data at sector 2048" || echo "non-empty U-Boot area: refused"
echo "######## RESULT: $FAILS failure(s)"
