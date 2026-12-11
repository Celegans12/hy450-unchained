#!/bin/sh
# Route B eMMC install, run ON THE PROJECTOR inside the FEL RAM test (busybox sh), 2026-12-11.
# Our SPL + U-Boot replace stock's first stage; stock's GPT is replaced by ours (5 partitions over the whole eMMC).
# Payloads come over the USB network from the PC (re/newos/223_route_b_pc.ps1 serves them); every write is read back.
#   sh inst.sh check            read-only: identity, GPT / raw-area state, the keep-area hash
#   sh inst.sh backup-sha       read-only: sha256 of the backup ranges (head = LBA 0..5555199, tail = last 34 sectors)
#   sh inst.sh rawboot          SPL -> LBA 16, u-boot.itb -> sector 2048 (needs stock or route-B GPT)
#   sh inst.sh gpt              stock GPT -> route-B GPT (needs our SPL already in place)
#   sh inst.sh data             hy450_* payloads into the route-B partitions (ONLY="a b" limits, for the model)
#   sh inst.sh restore          today's stock back from the PC backup (head + tail, uncompressed) - undoes all
# Never writes: secure storage, tuning data, vendor packages (the keep area 2-36 MiB is hashed before and after).
# Env for the PC model test: DISK (default /dev/mmcblk0), URL (default http://10.45.0.2:8000), KEEP (expected hash).
DISK=${DISK:-/dev/mmcblk0}; URL=${URL:-http://10.45.0.2:8000}; N=${DISK##*/}; T=/tmp/inst
SECTORS=61472768; GUID=88386fab9a562649966880941dcb40bc
SHA_STOCK_HEAD=a896f932cbd4e122e1beab2bbbe1c3d683cb8b7aa8f6bab049781aaf08c62107   # LBA 0-15
SHA_STOCK_TAIL=a959e886b841840c79db3471fecf91024c17a373131ed5b66a42906c53e070b3   # last 33 sectors
SHA_B_HEAD=2ad31a672f3d468876c6d9970a0c4dfc2fb37dd4cc2dd346a932c3a4828498dd
SHA_B_TAIL=570c4af74c878deeac56e7c20b8e53a9fcac990b3d34133504fb936b43a6b552
SHA_SPL=1c1f17d10df4072475eca8c874509c23a3f0038641f55a400abc5526391c1012; SPL_SECT=64
# u-boot.itb: the power-gate build since 2026-12-11 (verified on the device); the first install's gate-free build
# (d5429da9) still counts as ours, so a reinstall over it is allowed
SHA_ITB=5cc5b976609d842c0f91b40886228d9812c0f2b5d18332f6628e69de0ef6753f; ITB_SECT=1838; ITB_LBA=2048
SHA_ITB_NOGATE=d5429da9bac09474a6d11286b53cd5253b943bf06f40b322e0fe558433a21455
BOOT0_JULY=d78511fbd62bf55c3f488552dbc573fb6a8c5285badfc3d2c0f0893c1f3cfa17
HEAD_SECT=5555200; TAIL_LBA=61472734; TAIL_SECT=34
mkdir -p $T
die() { echo "FAIL $*"; exit 1; }
ok() { echo "OK   $*"; }
h() { dd if=$DISK bs=512 skip=$1 count=$2 2>/dev/null | sha256sum | cut -c1-64; }
hf() { sha256sum "$1" | cut -c1-64; }
dropc() { sync; echo 3 > /proc/sys/vm/drop_caches 2>/dev/null; blockdev --flushbufs $DISK 2>/dev/null; }
keep() { dd if=$DISK bs=1048576 skip=2 count=34 2>/dev/null | sha256sum | cut -c1-64; }   # 2 MiB .. 36 MiB
zero_sha() { dd if=/dev/zero bs=512 count=$1 2>/dev/null | sha256sum | cut -c1-64; }
gptstate() {
  hd=$(h 0 16)
  if [ "$hd" = $SHA_B_HEAD ] && [ "$(h 61472753 15)" = $SHA_B_TAIL ]; then echo routeb
  elif [ "$hd" = $SHA_STOCK_HEAD ] && [ "$(h 61472735 33)" = $SHA_STOCK_TAIL ]; then echo stock
  else echo "other head=$hd"; fi
}
splstate() { s=$(dd if=$DISK bs=512 skip=16 count=$SPL_SECT 2>/dev/null | sha256sum | cut -c1-64)
  [ $s = $SHA_SPL ] && echo ours && return; [ $s = $BOOT0_JULY ] && echo vendor-july && return; echo "other $s"; }
itbstate() { s=$(h $ITB_LBA $ITB_SECT); [ $s = $SHA_ITB ] && echo ours && return; [ $s = $SHA_ITB_NOGATE ] && echo ours-nogate && return; [ $s = $(zero_sha $ITB_SECT) ] && echo zero && return; echo "other $s"; }
identity() {
  [ "$(cat /sys/block/$N/size)" = $SECTORS ] || die "disk size $(cat /sys/block/$N/size)"
  [ "$(dd if=$DISK bs=1 skip=568 count=16 2>/dev/null | od -An -tx1 | tr -d ' \n')" = $GUID ] || die "disk GUID is not this projector's"
}
keepcheck() {  # $1 = when
  k=$(keep); [ -z "$KEEP" ] && { echo "     keep area 2-36 MiB: $k (no reference given)"; return; }
  [ "$k" = "$KEEP" ] && ok "keep area 2-36 MiB unchanged $1" || die "keep area 2-36 MiB CHANGED $1: $k"
}
pdev() { for p in /sys/block/$N/${N}p*; do [ "$(grep PARTNAME= $p/uevent | cut -d= -f2)" = "$1" ] && { echo /dev/${p##*/}; return; }; done; }
get() {  # name sha -> $T/name, verified
  wget -q -O $T/$1 $URL/$1 || die "cannot fetch $URL/$1"
  [ "$(hf $T/$1)" = "$2" ] || die "$1 downloaded with a wrong sha256"
}
case "$1" in
check)
  identity; ok "disk $DISK: size and GUID are this projector's"
  echo "GPT  $(gptstate)"; echo "SPL  $(splstate)"; echo "ITB  $(itbstate)"
  echo "KEEP $(keep)"
  wget -q -O $T/ping $URL/MANIFEST && ok "PC server reachable ($(wc -l < $T/ping) payloads)" || echo "WARN PC server not reachable at $URL"
  ;;
backup-sha)
  identity
  echo "HEAD $(dd if=$DISK bs=524288 count=$((HEAD_SECT / 1024)) 2>/dev/null | sha256sum | cut -c1-64) $((HEAD_SECT * 512))"
  echo "TAIL $(h $TAIL_LBA $TAIL_SECT) $((TAIL_SECT * 512))"
  ;;
rawboot)
  identity; KEEP=${KEEP:-$(keep)}
  g=$(gptstate); case "$g" in stock|routeb) ;; *) die "GPT is neither stock nor route-B: $g";; esac
  s=$(splstate); i=$(itbstate)
  [ "$s" = ours ] && [ "$i" = ours ] && { ok "our SPL and U-Boot already in place"; exit 0; }
  case "$s" in ours|vendor-july) ;; *) die "LBA 16 holds an unknown first stage: $s";; esac
  case "$i" in ours|ours-nogate|zero) ;; *) die "sectors $ITB_LBA.. are not empty: $i";; esac
  get spl.bin $SHA_SPL; get u-boot.itb $SHA_ITB
  blockdev --setrw $DISK
  dd if=$T/u-boot.itb of=$DISK bs=512 seek=$ITB_LBA count=$ITB_SECT conv=fsync,notrunc 2>/dev/null
  dd if=$T/spl.bin of=$DISK bs=512 seek=16 count=$SPL_SECT conv=fsync,notrunc 2>/dev/null
  dropc; blockdev --setro $DISK
  [ "$(itbstate)" = ours ] && ok "u-boot.itb written and read back" || die "u-boot.itb read-back: $(itbstate)"
  [ "$(splstate)" = ours ] && ok "SPL written and read back" || die "SPL read-back: $(splstate)"
  keepcheck "after rawboot"
  ;;
gpt)
  identity; KEEP=${KEEP:-$(keep)}; g=$(gptstate)
  [ "$g" = routeb ] && { ok "route-B GPT already in place"; exit 0; }
  [ "$g" = stock ] || die "GPT is neither stock nor route-B: $g"
  [ "$(splstate)" = ours ] && case "$(itbstate)" in ours|ours-nogate) true;; *) false;; esac || die "run rawboot first (our SPL/U-Boot must be in place before stock's GPT goes)"
  get gpt-primary-lba0-15.bin $SHA_B_HEAD; get gpt-backup-lba61472753-61472767.bin $SHA_B_TAIL
  blockdev --setrw $DISK
  dd if=$T/gpt-primary-lba0-15.bin of=$DISK bs=512 seek=0 count=16 conv=fsync,notrunc 2>/dev/null
  dd if=$T/gpt-backup-lba61472753-61472767.bin of=$DISK bs=512 seek=61472753 count=15 conv=fsync,notrunc 2>/dev/null
  dropc; blockdev --setro $DISK
  [ "$(gptstate)" = routeb ] && ok "route-B GPT written and read back" || die "read-back: $(gptstate)"
  keepcheck "after gpt"
  blockdev --rereadpt $DISK; sleep 1
  echo "PARTS $(grep -c "${N}p" /proc/partitions) (want 5): $(for p in /sys/block/$N/${N}p*; do grep PARTNAME= $p/uevent | cut -d= -f2; done | tr '\n' ' ')"
  ;;
data)
  identity; [ "$(gptstate)" = routeb ] || die "route-B GPT not in place"
  KEEP=${KEEP:-$(keep)}
  blockdev --rereadpt $DISK 2>/dev/null; sleep 1
  wget -q -O $T/MANIFEST $URL/MANIFEST || die "PC server not reachable"
  for n in ${ONLY:-hy450_boot hy450_system hy450_vendor hy450_metadata hy450_userdata}; do
    d=$(pdev $n); [ -n "$d" ] || die "no partition $n"
    line=$(grep " $n\$" $T/MANIFEST) || die "$n not in MANIFEST"
    set -- $line; want=$1; bytes=$2
    psz=$(( $(cat /sys/class/block/${d##*/}/size) * 512 ))
    [ $bytes -le $psz ] || die "$n: $bytes bytes > partition $psz"
    [ $(( bytes % 1048576 )) = 0 ] || die "$n: size not a MiB multiple"
    if [ "$(dd if=$d bs=1M count=$(( bytes / 1048576 )) 2>/dev/null | sha256sum | cut -c1-64)" = $want ]; then ok "$n already written"; continue; fi
    echo "     $n -> $d ($(( bytes / 1048576 )) MiB) $(date +%T)"
    blockdev --setrw $DISK; blockdev --setrw $d
    wget -q -O - $URL/$n.gz | gunzip | dd of=$d bs=1M conv=fsync 2>/dev/null
    dropc; blockdev --setro $d; blockdev --setro $DISK
    got=$(dd if=$d bs=1M count=$(( bytes / 1048576 )) 2>/dev/null | sha256sum | cut -c1-64)
    [ "$got" = $want ] && ok "$n written and read back $(date +%T)" || die "$n read-back $got != $want"
  done
  keepcheck "after data"
  ok "data phase complete"
  ;;
restore)
  identity
  wget -q -O $T/BACKUP.SUMS $URL/backup/BACKUP.SUMS || die "no backup/BACKUP.SUMS on the PC server"
  HS=$(grep " head$" $T/BACKUP.SUMS | cut -c1-64); TS=$(grep " tail$" $T/BACKUP.SUMS | cut -c1-64)
  [ ${#HS} = 64 ] && [ ${#TS} = 64 ] || die "BACKUP.SUMS incomplete"
  wget -q -O $T/tail.bin $URL/backup/tail.bin || die "tail download"
  [ "$(hf $T/tail.bin)" = $TS ] || die "backup tail has a wrong sha256"
  echo "     head (2712.5 MiB) from the PC $(date +%T)"
  blockdev --setrw $DISK
  wget -q -O - $URL/backup/head.bin | dd of=$DISK bs=524288 count=$((HEAD_SECT / 1024)) conv=fsync 2>/dev/null
  dd if=$T/tail.bin of=$DISK bs=512 seek=$TAIL_LBA count=$TAIL_SECT conv=fsync,notrunc 2>/dev/null
  dropc; blockdev --setro $DISK
  [ "$(dd if=$DISK bs=524288 count=$((HEAD_SECT / 1024)) 2>/dev/null | sha256sum | cut -c1-64)" = $HS ] && ok "head restored and read back $(date +%T)" || die "head read-back differs"
  [ "$(h $TAIL_LBA $TAIL_SECT)" = $TS ] && ok "tail restored and read back" || die "tail read-back differs"
  echo "GPT  $(gptstate)   SPL $(splstate)   ITB $(itbstate)"
  blockdev --rereadpt $DISK; echo "PARTS $(grep -c "${N}p" /proc/partitions) (stock: 26)"
  ;;
*) echo "usage: sh inst.sh check|backup-sha|rawboot|gpt|data|restore"; exit 2;;
esac
