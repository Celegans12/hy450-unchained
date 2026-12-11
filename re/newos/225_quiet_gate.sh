#!/system/bin/sh
# Quiet boot + power gate, run ON THE PROJECTOR from our running Android as root (adb root), 2026-12-11.
# Files pushed first to $F (default /data/local/tmp/qg): boot-quiet.scr, boot-verbose.scr, u-boot-gate.itb,
# u-boot-nogate.itb (all from device-audit/emmc-install-20261211/route-b/quiet-gate).
#   sh 225_quiet_gate.sh check     read-only: identity, which U-Boot / boot.scr is in place, keep-area hash
#   sh 225_quiet_gate.sh write     boot.scr -> quiet, u-boot.itb (sector 2048) -> gate build; each read back
#   sh 225_quiet_gate.sh rollback  boot.scr -> verbose, u-boot.itb -> the installed gate-free build
# Touches only: the 1838 sectors of u-boot.itb at sector 2048 and the file boot.scr in hy450_boot. Never the SPL
# (LBA 16), the GPT, the keep area 2-36 MiB (hashed before and after) or any other partition.
# Env for the PC model test: DISK, BOOTDIR (hy450_boot mount), F, KEEP.
DISK=${DISK:-/dev/block/mmcblk0}; BOOTDIR=${BOOTDIR:-/mnt/vendor/hy450log}; F=${F:-/data/local/tmp/qg}
SECTORS=61472768; GUID=88386fab9a562649966880941dcb40bc
SHA_B_HEAD=2ad31a672f3d468876c6d9970a0c4dfc2fb37dd4cc2dd346a932c3a4828498dd
SHA_SPL=1c1f17d10df4072475eca8c874509c23a3f0038641f55a400abc5526391c1012
ITB_LBA=2048; ITB_SECT=1838
SHA_ITB_NOGATE=d5429da9bac09474a6d11286b53cd5253b943bf06f40b322e0fe558433a21455
SHA_ITB_GATE=5cc5b976609d842c0f91b40886228d9812c0f2b5d18332f6628e69de0ef6753f
SHA_SCR_VERBOSE=f126f8167e46a4b221072379597dd7262e4093948d776030f71294efaa1748ab
SHA_SCR_QUIET=c1681f7d54e04689327c926521ce0a05eb632fdaab360b568f3e61b6171e30b8
die() { echo "FAIL $*"; exit 1; }
ok() { echo "OK   $*"; }
h() { dd if=$DISK bs=512 skip=$1 count=$2 2>/dev/null | sha256sum | cut -c1-64; }
hf() { sha256sum "$1" | cut -c1-64; }
keep() { dd if=$DISK bs=1048576 skip=2 count=34 2>/dev/null | sha256sum | cut -c1-64; }
dropc() { sync; { echo 3 > /proc/sys/vm/drop_caches; } 2>/dev/null; blockdev --flushbufs $DISK 2>/dev/null; }
sz() { if [ -b $DISK ]; then blockdev --getsz $DISK; else echo $(( $(stat -c %s $DISK) / 512 )); fi; }
identity() {
  [ "$(sz)" = $SECTORS ] || die "disk size $(sz) sectors"
  [ "$(dd if=$DISK bs=1 skip=568 count=16 2>/dev/null | od -An -tx1 | tr -d ' \n')" = $GUID ] || die "disk GUID is not this projector's"
  [ "$(h 0 16)" = $SHA_B_HEAD ] || die "GPT is not our route-B GPT"
  [ "$(h 16 64)" = $SHA_SPL ] || die "LBA 16 does not hold our SPL"
  [ -f $BOOTDIR/hy450.dtb ] && [ -f $BOOTDIR/boot.scr ] || die "$BOOTDIR is not hy450_boot"
}
itbstate() { s=$(h $ITB_LBA $ITB_SECT); [ $s = $SHA_ITB_NOGATE ] && echo nogate && return; [ $s = $SHA_ITB_GATE ] && echo gate && return; echo "other $s"; }
scrstate() { s=$(hf $BOOTDIR/boot.scr); [ $s = $SHA_SCR_VERBOSE ] && echo verbose && return; [ $s = $SHA_SCR_QUIET ] && echo quiet && return; echo "other $s"; }
need() { [ "$(hf $F/$1)" = "$2" ] || die "$F/$1 missing or wrong sha256"; }
put_scr() {  # file sha: copy next to boot.scr, then rename over it (never a half-written boot.scr)
  need $1 $2
  cp $F/$1 $BOOTDIR/boot.scr.new && sync
  [ "$(hf $BOOTDIR/boot.scr.new)" = $2 ] || die "boot.scr.new copy wrong"
  mv $BOOTDIR/boot.scr.new $BOOTDIR/boot.scr && sync; dropc
  [ "$(hf $BOOTDIR/boot.scr)" = $2 ] && ok "boot.scr = $1 (read back)" || die "boot.scr read-back"
}
precheck() {  # scrfile scrsha itbfile itbsha: everything is checked before the first write
  identity; need $1 $2; need $3 $4
  [ $(stat -c %s $F/$3) = $((ITB_SECT * 512)) ] || die "$3 is not $ITB_SECT sectors"
  case "$(itbstate)" in nogate|gate) ;; *) die "sector $ITB_LBA holds an unknown U-Boot: $(itbstate)";; esac
  case "$(scrstate)" in verbose|quiet) ;; *) die "boot.scr is unknown: $(scrstate)";; esac
}
put_itb() {  # file sha
  k0=$(keep)
  [ -b $DISK ] && blockdev --setrw $DISK
  dd if=$F/$1 of=$DISK bs=512 seek=$ITB_LBA count=$ITB_SECT conv=notrunc,fsync 2>/dev/null
  dropc
  [ "$(h $ITB_LBA $ITB_SECT)" = $2 ] && ok "u-boot.itb = $1 (read back)" || die "u-boot.itb read-back: $(itbstate)"
  [ "$(h 16 64)" = $SHA_SPL ] && ok "SPL unchanged" || die "SPL CHANGED"
  [ "$(keep)" = "$k0" ] && ok "keep area 2-36 MiB unchanged ($k0)" || die "keep area CHANGED"
  [ -z "$KEEP" ] || [ "$k0" = "$KEEP" ] || die "keep area differs from the install's reference"
}
case "$1" in
check)
  identity; ok "this projector, route-B GPT, our SPL, hy450_boot at $BOOTDIR"
  echo "ITB  $(itbstate)"; echo "SCR  $(scrstate)"; echo "KEEP $(keep)"
  ;;
write)
  precheck boot-quiet.scr $SHA_SCR_QUIET u-boot-gate.itb $SHA_ITB_GATE
  put_scr boot-quiet.scr $SHA_SCR_QUIET
  put_itb u-boot-gate.itb $SHA_ITB_GATE
  echo "ITB  $(itbstate)   SCR $(scrstate)"
  ;;
rollback)
  precheck boot-verbose.scr $SHA_SCR_VERBOSE u-boot-nogate.itb $SHA_ITB_NOGATE
  put_scr boot-verbose.scr $SHA_SCR_VERBOSE
  put_itb u-boot-nogate.itb $SHA_ITB_NOGATE
  echo "ITB  $(itbstate)   SCR $(scrstate)"
  ;;
*) echo "usage: sh 225_quiet_gate.sh check|write|rollback"; exit 2;;
esac
