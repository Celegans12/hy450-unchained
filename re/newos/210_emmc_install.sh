#!/bin/bash
# Install build 2e on the projector's eMMC (design A1, wiki/own-os-emmc-install.md "Install tool"), 2026-12-11.
# DEFAULT = DRY RUN: every check runs (read-only) and every write is printed with its offset, size and sha256,
# nothing is written. A real run needs --write. Never run it against a device without the user's OK.
#
# The eMMC reaches the PC as a USB drive through upstream's installer U-Boot (re/newos/208: FEL-loaded, no env,
# bootcmd "usb start; ums 0 mmc 1", mmc1 = soc/4022000.mmc on our board), attached to WSL with usbipd. The
# user's stick (login: hy450_metadata + hy450_userdata) goes into the PC at the same time.
#
#   wsl -u root env HOME=~ bash 210_emmc_install.sh --target /dev/sdX --stick /dev/sdY --slot b \
#       [--phase gpt|data|boot|all] [--write] [--image FILE] [--chain FILE] [--restore-dir DIR] [--accept-boot0]
#   ... --target /dev/sdX --restore DIR [--write]      (write the saved restore copies back)
#
# Phases (run in this order, each re-checks the eMMC state; the user can stop between them):
#   gpt   new GPT: LBA 0-15 (protective MBR, header, 56 entries; boot0 at LBA 16 untouched) + the backup GPT in the
#         last 15 sectors, from 192's saved model (~/build/h713/emmc-plan). Stock partitions 1-25 unchanged, UDISK
#         26.7 -> 2 GiB (its old contents are lost: stock as a fallback needs a data reset), hy450_* 27-31 added.
#         -> boot stock once (it must still find its partitions with the 56-entry table).
#   data  hy450_boot/system/vendor from the 2e stick image, hy450_metadata + hy450_userdata copied from the stick,
#         userdata e2fsck'd and resize2fs'd to the partition (20.1 GiB): keeps the user's login.
#         -> test without touching the boot slot: stock `adb reboot bootloader`, `fastboot boot chain-emmc-fastboot.img`.
#   boot  the active slot's boot partition (stock U-Boot reads boot<slot_suffix>) = chain-emmc.img.
# Every write is read back (page cache dropped on a block device) and compared by sha256. Before the first write
# of a run, the current GPT (LBA 0-33 + the last 34 sectors), boot_<slot> and misc are saved to the restore dir.
# The target may also be a regular FILE of the eMMC's exact size (a model, for testing the script itself).
set -euo pipefail
PROJ=<project>; N=$PROJ/re/newos
BK=$PROJ/backup; BK2=$PROJ/backup-20261202
PLAN=${PLAN:-$HOME/build/h713/emmc-plan}
IMAGE=$HOME/build/h713/hy450m-usb.img; CHAIN=$PLAN/chain-emmc.img
SECTORS=61472768          # eMMC size in 512-byte sectors (stock backup GPT at the last LBA, backup/gpt-backup-tail.bin)
TARGET=""; STICK=""; SLOT=""; PHASE=all; WRITE=0; RESTORE_DIR=""; RESTORE_FROM=""; ACCEPT_BOOT0=0
while [ $# -gt 0 ]; do
  case $1 in
    --target) TARGET=$2; shift ;;   --stick) STICK=$2; shift ;;   --slot) SLOT=$2; shift ;;
    --phase) PHASE=$2; shift ;;     --image) IMAGE=$2; shift ;;   --chain) CHAIN=$2; shift ;;
    --restore-dir) RESTORE_DIR=$2; shift ;;  --restore) RESTORE_FROM=$2; shift ;;
    --accept-boot0) ACCEPT_BOOT0=1 ;;  --write) WRITE=1 ;;
    *) echo "unknown argument $1"; exit 2 ;;
  esac; shift
done
RUN=$([ $WRITE = 1 ] && echo WRITE || echo "DRY RUN")
say() { echo "[$RUN] $*"; }
die() { echo "[$RUN] STOP: $*"; exit 1; }
ok() { echo "[$RUN]   ok: $*"; }
step() { echo; echo "[$RUN] == $*"; }
[ $(id -u) = 0 ] || die "run as root (wsl -u root env HOME=~ ...)"
[ -n "$TARGET" ] || die "--target /dev/sdX (the eMMC exposed by the installer U-Boot) is required, also for a dry run"
[ -e "$TARGET" ] || die "$TARGET does not exist"
ISDEV=0; [ -b "$TARGET" ] && ISDEV=1

# ---- helpers ------------------------------------------------------------------------------------------------
size_of() { if [ -b "$1" ]; then blockdev --getsize64 "$1"; else stat -c %s "$1"; fi; }
flush() { if [ -b "$1" ]; then blockdev --flushbufs "$1"; echo 3 > /proc/sys/vm/drop_caches; fi; }
# sha256 of <len> bytes of <file> at byte <off>
sha_at() { dd if="$1" bs=1M skip=$2 count=$3 iflag=skip_bytes,count_bytes status=none | sha256sum | cut -c1-64; }
sha_file() { sha256sum "$1" | cut -c1-64; }
gpt_list() { python3 $N/gpt_part_uuid.py "$1" --list; }
# part <gpt source> <name> -> "first last" (LBA)
part() { python3 $N/gpt_part_uuid.py "$1" "$2" | awk '{print $2, $3}'; }
# put <src file> <src byte offset> <len> <target byte offset> <label>: write, read back, compare
put() {
  local src=$1 soff=$2 len=$3 toff=$4 label=$5 want got
  want=$(sha_at "$src" $soff $len)
  say "write $label: $len bytes from $(basename "$src")@$soff to $TARGET@$toff (LBA $((toff / 512))-$(( (toff + len - 1) / 512 ))), sha256 $want"
  [ $WRITE = 1 ] || return 0
  dd if="$src" of="$TARGET" bs=1M skip=$soff count=$len seek=$toff iflag=skip_bytes,count_bytes oflag=seek_bytes conv=notrunc,fsync status=none
  flush "$TARGET"
  got=$(sha_at "$TARGET" $toff $len)
  [ "$got" = "$want" ] || die "read-back of $label differs: $got != $want"
  ok "$label read back, sha256 matches"
}
ext4_magic_at() { [ "$(od -An -tx1 -j $(( $2 + 1080 )) -N2 "$1" | tr -d ' ')" = 53ef ]; }
ext4_uuid_at() { od -An -tx1 -j $(( $2 + 1128 )) -N16 "$1" | tr -d ' \n'; }

# ---- the eMMC: is it THIS projector's? -----------------------------------------------------------------------
step "target $TARGET: identity"
[ "$(size_of "$TARGET")" = $((SECTORS * 512)) ] || die "size $(size_of "$TARGET") != $((SECTORS * 512)) (the HY450's eMMC)"
ok "size $((SECTORS * 512)) bytes = the HY450 eMMC"
if [ $ISDEV = 1 ]; then
  d=$(basename "$(readlink -f "$TARGET")")
  grep -q "^/dev/$d" /proc/mounts && die "$TARGET has mounted partitions"
  v=$(udevadm info -q property -n "$TARGET" 2>/dev/null | sed -n 's/^ID_VENDOR_ID=//p' || true)
  [ "$v" = 1f3a ] && ok "USB vendor 1f3a (Allwinner, the installer U-Boot's gadget)" || say "note: USB vendor id '$v' (expected 1f3a from the installer U-Boot)"
fi
dd if="$TARGET" bs=512 count=34 status=none > /tmp/hy450-t-head.bin
dd if="$TARGET" bs=512 skip=$((SECTORS - 34)) count=34 status=none > /tmp/hy450-t-tail.bin
cmp -s <(head -c 8192 /tmp/hy450-t-head.bin) <(head -c 8192 $BK/emmc-head-2713MiB.img) && STATE=stock ||
  { cmp -s <(head -c 8192 /tmp/hy450-t-head.bin) $PLAN/gpt-primary-planned.bin && STATE=planned || STATE=unknown; }
[ $STATE != unknown ] || die "LBA 0-15 match neither the stock GPT (backup/) nor the planned one: not this projector, or changed since"
ok "GPT state: $STATE"
DG_T=$(od -An -tx1 -j $((512 + 56)) -N16 /tmp/hy450-t-head.bin | tr -d ' \n'); DG_B=$(od -An -tx1 -j $((512 + 56)) -N16 $BK/emmc-head-2713MiB.img | tr -d ' \n')
[ "$DG_T" = "$DG_B" ] && ok "GPT disk GUID $DG_T = the backup's (this projector)" || die "disk GUID $DG_T != backup $DG_B"
if [ $STATE = stock ]; then
  cmp -s /tmp/hy450-t-tail.bin $BK/gpt-backup-tail.bin && ok "backup GPT (last 34 sectors) = backup/gpt-backup-tail.bin" || die "backup GPT differs from backup/"
else
  cmp -s <(tail -c $((15 * 512)) /tmp/hy450-t-tail.bin) $PLAN/gpt-backup-planned.bin && ok "backup GPT = the planned one" || die "backup GPT is not the planned one"
fi
# partitions 1-25 (stock) unchanged in either state
diff <(gpt_list "$TARGET" | awk '$1 <= 25') <(gpt_list $BK/emmc-head-2713MiB.img | awk '$1 <= 25') >/dev/null && ok "partitions 1-25 = stock (names, GUIDs, ranges)" || die "stock partitions 1-25 differ"
# boot0: both copies (LBA 16 and 256, 32 KiB each) = the backup's (Feb) or the July boot0 the vendor OTA burns
B0=unknown
for o in 8192 131072; do
  t=$(sha_at "$TARGET" $o 32768)
  if [ "$t" = "$(sha_at $BK/emmc-head-2713MiB.img $o 32768)" ]; then b="backup (Feb)"
  elif [ "$t" = "$(sha_file $PROJ/re/bootloader/work/fw/boot0_sdcard.fex)" ]; then b="July boot0_sdcard.fex"
  elif [ "$(dd if="$TARGET" bs=1 skip=$((o + 4)) count=8 status=none)" = "eGON.BT0" ]; then b="eGON.BT0, other version"
  else die "no boot0 at byte $o"; fi
  say "boot0 copy at $o: $b"; B0=$b
done
[ "$B0" = "eGON.BT0, other version" ] && [ $ACCEPT_BOOT0 = 0 ] && die "boot0 is neither the backup's nor July's: check, then --accept-boot0 (boot0 is never written here)"
ok "boot0 present (never written by this tool)"
# active slot: misc's bootloader_control (what stock U-Boot picks)
read -r MF ML <<< "$(part "$TARGET" misc)"
AB=$(python3 $N/misc_ab_slot.py "$TARGET" --offset $((MF * 512)))
say "misc bootloader_control: $AB (slot prio/tries/successful)"
[ -n "$SLOT" ] || die "--slot a|b required: the slot stock boots (getprop ro.boot.slot_suffix on stock; misc says ${AB%% *})"
[ "${AB%% *}" = "$SLOT" ] || die "misc says slot ${AB%% *} is active, --slot $SLOT"
read -r BF BL <<< "$(part "$TARGET" boot_$SLOT)"
BOOT_OFF=$((BF * 512)); BOOT_LEN=$(( (BL - BF + 1) * 512 ))
ok "active slot $SLOT: boot_$SLOT at LBA $BF-$BL ($((BOOT_LEN >> 20)) MiB)"
CUR=$(sha_at "$TARGET" $BOOT_OFF $BOOT_LEN)
for f in $BK2/boot_$SLOT.img $BK/partitions/boot_$SLOT.img; do
  [ -f $f ] && [ "$(sha_file $f)" = "$CUR" ] && say "boot_$SLOT now = $f"
done
[ -f "$CHAIN" ] && [ "$(sha_at "$TARGET" $BOOT_OFF $(stat -c %s "$CHAIN"))" = "$(sha_file "$CHAIN")" ] && say "boot_$SLOT already starts with $(basename "$CHAIN")"

# ---- restore mode ---------------------------------------------------------------------------------------------
if [ -n "$RESTORE_FROM" ]; then
  step "restore from $RESTORE_FROM"
  (cd "$RESTORE_FROM" && sha256sum -c --quiet SHA256SUMS) || die "restore copies fail their SHA256SUMS"
  [ "$(od -An -tx1 -j $((512 + 56)) -N16 "$RESTORE_FROM/lba0-33.bin" | tr -d ' \n')" = "$DG_T" ] || die "restore copies are from another disk"
  RSLOT=$(cat "$RESTORE_FROM/slot")
  read -r RF RL <<< "$(part "$RESTORE_FROM/lba0-33.bin" boot_$RSLOT 2>/dev/null || part "$TARGET" boot_$RSLOT)"
  put "$RESTORE_FROM/boot_$RSLOT.img" 0 $(stat -c %s "$RESTORE_FROM/boot_$RSLOT.img") $((RF * 512)) "boot_$RSLOT (saved copy)"
  put "$RESTORE_FROM/lba0-33.bin" 0 8192 0 "GPT LBA 0-15 (saved)"
  put "$RESTORE_FROM/tail34.bin" 0 $((34 * 512)) $(( (SECTORS - 34) * 512 )) "backup GPT, last 34 sectors (saved)"
  say "restore done (the hy450_* data stays on the disk but outside any partition; stock needs a data reset if UDISK was cut)"
  exit 0
fi

# ---- sources ----------------------------------------------------------------------------------------------
step "sources"
for f in gpt-primary-planned.bin gpt-backup-planned.bin; do [ -f $PLAN/$f ] || die "$PLAN/$f missing (run 192)"; done
[ $(stat -c %s $PLAN/gpt-primary-planned.bin) = 8192 ] && [ $(stat -c %s $PLAN/gpt-backup-planned.bin) = 7680 ] || die "planned GPT files have the wrong size"
diff <(gpt_list $PLAN/gpt-primary-planned.bin | awk '$1 <= 25') <(gpt_list $BK/emmc-head-2713MiB.img | awk '$1 <= 25') >/dev/null && ok "planned GPT: CRCs ok, partitions 1-25 = stock" || die "planned GPT partitions 1-25 differ from stock"
[ "$(od -An -tx1 -j $((512 + 56)) -N16 $PLAN/gpt-primary-planned.bin | tr -d ' \n')" = "$DG_B" ] && ok "planned GPT keeps the disk GUID" || die "planned GPT has another disk GUID"
# the planned backup header must describe itself (alternate LBA = last sector, entries right before it)
python3 - "$PLAN/gpt-backup-planned.bin" $SECTORS <<'EOF' || die "planned backup GPT header inconsistent"
import struct, sys, zlib
b = open(sys.argv[1], 'rb').read(); n = int(sys.argv[2])
h = b[-512:]
assert h[:8] == b'EFI PART'
hs = struct.unpack_from('<I', h, 12)[0]; crc = struct.unpack_from('<I', h, 16)[0]
x = bytearray(h[:hs]); x[16:20] = bytes(4); assert zlib.crc32(bytes(x)) & 0xffffffff == crc
my, alt, first, last = struct.unpack_from('<QQQQ', h, 24); elba, ne, es, ecrc = struct.unpack_from('<QIII', h, 72)
assert my == n - 1 and alt == 1 and elba == n - 15 and ne * es == 14 * 512
assert zlib.crc32(b[:ne * es]) & 0xffffffff == ecrc
EOF
ok "planned backup GPT header: at LBA $((SECTORS - 1)), entries at $((SECTORS - 15)), CRCs ok"
declare -A TF TL
for p in hy450_boot hy450_system hy450_vendor hy450_metadata hy450_userdata; do
  read -r f l <<< "$(part $PLAN/gpt-primary-planned.bin $p)"; TF[$p]=$f; TL[$p]=$l
done
[ ${TF[hy450_boot]} -gt $((5555200 + 2 * 2097152 - 1)) ] || die "hy450_boot would overlap UDISK"
ok "planned: hy450_boot ${TF[hy450_boot]}.., hy450_userdata ..${TL[hy450_userdata]} (last usable $((SECTORS - 16)))"
[ ${TL[hy450_userdata]} -le $((SECTORS - 16)) ] || die "userdata reaches the backup GPT"
# 2e stick image (system/vendor/boot)
[ -f "$IMAGE" ] || die "image $IMAGE missing"
SH=$(ls $PROJ/images/hy450m-usb-build2e-*.img.sha256 2>/dev/null | tail -1 || true)
if [ -n "$SH" ]; then
  [ "$(sha_file "$IMAGE")" = "$(cut -c1-64 "$SH")" ] && ok "image = $(basename "$SH" .sha256) (sha256)" || die "$IMAGE does not match $SH"
else say "note: no images/hy450m-usb-build2e-*.sha256 to compare the image with"; fi
declare -A SF SL
for p in hy450_boot hy450_system hy450_vendor; do
  read -r f l <<< "$(part "$IMAGE" $p)"; SF[$p]=$f; SL[$p]=$l
  [ $(( l - f )) -le $(( TL[$p] - TF[$p] )) ] || die "$p in the image is larger than the eMMC partition"
  ext4_magic_at "$IMAGE" $((f * 512)) || die "$p in the image has no ext4 superblock"
done
ok "image partitions hy450_boot/system/vendor: ext4, fit"
# chain image
[ -f "$CHAIN" ] || die "$CHAIN missing (run 191)"
(cd "$(dirname "$CHAIN")" && sha256sum -c --quiet "$(basename "$CHAIN").sha256") && ok "$(basename "$CHAIN") sha256 file" || die "chain image sha256"
[ "$(od -An -tx1 -N4 "$CHAIN" | tr -d ' ')" = 27051956 ] || die "chain image is not a uImage"
[ $(stat -c %s "$CHAIN") -le $BOOT_LEN ] || die "chain image larger than boot_$SLOT"
UB=$(python3 $N/gpt_part_uuid.py $PLAN/gpt-primary-planned.bin hy450_boot | cut -d' ' -f1)
grep -aq "androidboot.boot_part_uuid=$UB" "$CHAIN" && ok "chain image names hy450_boot $UB = the GPT written here" || die "chain image's boot_part_uuid is not the planned GPT's hy450_boot ($UB): rebuild it with 191"
# the stick (login)
if [ "$PHASE" = data ] || [ "$PHASE" = all ]; then
  [ -n "$STICK" ] && [ -e "$STICK" ] || die "--stick /dev/sdY (the user's stick, in the PC) is required for the data phase"
  [ "$(readlink -f "$STICK")" != "$(readlink -f "$TARGET")" ] || die "stick = target"
  if [ -b "$STICK" ]; then grep -q "^$(readlink -f "$STICK")" /proc/mounts && die "the stick has mounted partitions"; fi
  [ "$(od -An -tx1 -j $((512 + 56)) -N16 "$STICK" | tr -d ' \n')" != "$DG_T" ] || die "the stick carries the eMMC's disk GUID"
  declare -A KF KL
  for p in hy450_metadata hy450_userdata; do
    read -r f l <<< "$(part "$STICK" $p)"; KF[$p]=$f; KL[$p]=$l
    [ $(( l - f )) -le $(( TL[$p] - TF[$p] )) ] || die "the stick's $p is larger than the eMMC partition"
    ext4_magic_at "$STICK" $((f * 512)) || die "the stick's $p has no ext4 superblock"
  done
  ok "stick: hy450_metadata $(( (KL[hy450_metadata] - KF[hy450_metadata] + 1) / 2048 )) MiB, hy450_userdata $(( (KL[hy450_userdata] - KF[hy450_userdata] + 1) / 2048 )) MiB, both ext4, fit"
  for p in hy450_metadata hy450_userdata; do
    L=$(losetup -f --show -r -o $((KF[$p] * 512)) --sizelimit $(( (KL[$p] - KF[$p] + 1) * 512 )) "$STICK")
    if e2fsck -fn $L > /tmp/hy450-fsck-$p.txt 2>&1; then ok "stick $p: e2fsck -fn clean"; else say "note: stick $p e2fsck -fn: $(tail -1 /tmp/hy450-fsck-$p.txt) (journal replay/fix happens on the eMMC copy, the stick stays untouched)"; fi
    losetup -d $L
  done
fi

# ---- restore copies --------------------------------------------------------------------------------------
RD=${RESTORE_DIR:-$PROJ/device-audit/emmc-install-$(date +%Y%m%d-%H%M)}
step "restore copies -> $RD"
say "save LBA 0-33, the last 34 sectors, boot_$SLOT ($((BOOT_LEN >> 20)) MiB, sha256 $CUR) and misc"
if [ $WRITE = 1 ]; then
  mkdir -p "$RD"
  cp /tmp/hy450-t-head.bin "$RD/lba0-33.bin"; cp /tmp/hy450-t-tail.bin "$RD/tail34.bin"
  dd if="$TARGET" of="$RD/boot_$SLOT.img" bs=1M skip=$BOOT_OFF count=$BOOT_LEN iflag=skip_bytes,count_bytes status=none
  dd if="$TARGET" of="$RD/misc.img" bs=1M skip=$((MF * 512)) count=$(( (ML - MF + 1) * 512 )) iflag=skip_bytes,count_bytes status=none
  echo $SLOT > "$RD/slot"; echo "$STATE" > "$RD/gpt-state"
  [ "$(sha_file "$RD/boot_$SLOT.img")" = "$CUR" ] || die "saved boot_$SLOT differs from the device"
  (cd "$RD" && sha256sum lba0-33.bin tail34.bin boot_$SLOT.img misc.img > SHA256SUMS)
  ok "restore copies saved and hashed"
fi

# ---- phases -----------------------------------------------------------------------------------------------
want() { [ "$PHASE" = all ] || [ "$PHASE" = "$1" ]; }
if want gpt; then
  step "phase gpt"
  if [ $STATE = planned ]; then ok "the planned GPT is already on the eMMC"; else
    put $PLAN/gpt-primary-planned.bin 0 8192 0 "primary GPT (LBA 0-15)"
    put $PLAN/gpt-backup-planned.bin 0 7680 $(( (SECTORS - 15) * 512 )) "backup GPT (last 15 sectors)"
    if [ $WRITE = 1 ]; then
      gpt_list "$TARGET" | awk '$1 >= 26' | sed "s/^/[$RUN]   now: /"; STATE=planned
    fi
  fi
  say "next: boot stock once (power on, no stick): it must start normally with the 56-entry table"
fi
if want data; then
  step "phase data"
  [ $STATE = planned ] || [ $WRITE = 0 ] || die "the planned GPT is not on the eMMC (phase gpt first)"
  for p in hy450_boot hy450_system hy450_vendor; do
    put "$IMAGE" $((SF[$p] * 512)) $(( (SL[$p] - SF[$p] + 1) * 512 )) $((TF[$p] * 512)) "$p (2e image)"
  done
  for p in hy450_metadata hy450_userdata; do
    put "$STICK" $((KF[$p] * 512)) $(( (KL[$p] - KF[$p] + 1) * 512 )) $((TF[$p] * 512)) "$p (from the stick)"
  done
  TLEN=$(( (TL[hy450_userdata] - TF[hy450_userdata] + 1) * 512 ))
  say "e2fsck -fy + resize2fs hy450_userdata on the eMMC to $TLEN bytes ($((TLEN >> 20)) MiB), e2fsck -fn after"
  if [ $WRITE = 1 ]; then
    L=$(losetup -f --show -o $((TF[hy450_userdata] * 512)) --sizelimit $TLEN "$TARGET")
    e2fsck -fy $L > /tmp/hy450-fsck-ud.txt 2>&1 || [ $? -le 1 ] || { losetup -d $L; die "e2fsck on the copy failed: $(tail -2 /tmp/hy450-fsck-ud.txt)"; }
    resize2fs $L > /tmp/hy450-resize.txt 2>&1 || { losetup -d $L; die "resize2fs: $(tail -2 /tmp/hy450-resize.txt)"; }
    e2fsck -fn $L > /tmp/hy450-fsck-ud2.txt 2>&1 || { losetup -d $L; die "e2fsck after resize: $(tail -2 /tmp/hy450-fsck-ud2.txt)"; }
    BC=$(dumpe2fs -h $L 2>/dev/null | awk -F: '/^Block count/ {gsub(/ /,"",$2); print $2}'); BS=$(dumpe2fs -h $L 2>/dev/null | awk -F: '/^Block size/ {gsub(/ /,"",$2); print $2}')
    losetup -d $L
    ok "userdata: $((BC * BS >> 20)) MiB filesystem in a $((TLEN >> 20)) MiB partition, clean"
  fi
  say "next: stock \`adb reboot bootloader\`, then \`fastboot boot chain-emmc-fastboot.img\` (boot slot still stock)"
fi
if want boot; then
  step "phase boot"
  if [ $WRITE = 1 ]; then
    [ $STATE = planned ] || die "the planned GPT is not on the eMMC"
    for p in hy450_boot hy450_system hy450_vendor hy450_metadata hy450_userdata; do
      ext4_magic_at "$TARGET" $((TF[$p] * 512)) || die "$p on the eMMC has no ext4 superblock (phase data first)"
    done
    [ "$(ext4_uuid_at "$TARGET" $((TF[hy450_system] * 512)))" = "$(ext4_uuid_at "$IMAGE" $((SF[hy450_system] * 512)))" ] || die "hy450_system on the eMMC is not the 2e image's"
    ok "hy450_* on the eMMC: ext4, system = the 2e image's filesystem"
  fi
  put "$CHAIN" 0 $(stat -c %s "$CHAIN") $BOOT_OFF "boot_$SLOT = $(basename "$CHAIN")"
fi

step "restore path"
echo "  saved copies: $RD (lba0-33.bin, tail34.bin, boot_$SLOT.img, misc.img, SHA256SUMS)"
echo "  boot stock again: stock fastboot (adb reboot bootloader / the pinhole): fastboot flash boot_$SLOT $RD/boot_$SLOT.img"
echo "     (also in $BK2/boot_$SLOT.img if that matched above), or via the installer U-Boot:"
echo "     bash 210_emmc_install.sh --target /dev/sdX --restore $RD --write   (boot_$SLOT + stock GPT back)"
echo "  stock GPT by hand: LBA 0-15 = $RD/lba0-33.bin first 8192 bytes (= backup/emmc-head LBA 0-8 + zero 9-15),"
echo "     last 34 sectors = $RD/tail34.bin (= backup/gpt-backup-tail.bin); never write backup/ LBA 16+ blindly"
echo "  stock's UDISK keeps only its first 2 GiB: stock Android needs a data reset after a restore"
echo "  FEL stays: boot0 untouched (pinhole / adb reboot efex)"
[ $WRITE = 1 ] || echo "[DRY RUN] nothing was written. Add --write for a real run (with the user's OK)."
