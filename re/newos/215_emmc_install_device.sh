#!/bin/sh
# eMMC install, run ON THE PROJECTOR inside the FEL RAM test (busybox sh), 2026-12-11.
# Replaces the ums/Windows path (that exposure damaged the GPT on 2026-12-11). Payloads come over the USB network
# from a PC http server (re/newos/216_emmc_serve.ps1), are written with dd and read back by sha256.
#   sh inst.sh check            read-only: identity, GPT state, stock partitions, boot0
#   sh inst.sh gpt              write the planned GPT (LBA 0-15 + last 15 sectors), read back, re-read the table
#   sh inst.sh data             write hy450_boot/system/vendor/metadata/userdata (planned GPT must be in place)
#   sh inst.sh restore          write stock's GPT back (LBA 0-15 + last 33 sectors)
# Env for the PC model test: DISK (default /dev/mmcblk0), URL (default http://10.45.0.2:8000).
# Never writes boot0, packages, secure storage, partitions 1-25, or the boot slot.
DISK=${DISK:-/dev/mmcblk0}; URL=${URL:-http://10.45.0.2:8000}; N=${DISK##*/}; T=/tmp/inst
SECTORS=61472768; GUID=88386fab9a562649966880941dcb40bc
SHA_PLAN_HEAD=0b030b6f2865d83dba3e9e6e1e03ea33288409290db43295a258e1f3db0fcc9d
SHA_PLAN_TAIL=6dc627bf90e0f7a1337650131405ca5e980f19368c151aa0a540b0145d83e123
SHA_STOCK_HEAD=a896f932cbd4e122e1beab2bbbe1c3d683cb8b7aa8f6bab049781aaf08c62107
SHA_STOCK_TAIL=a959e886b841840c79db3471fecf91024c17a373131ed5b66a42906c53e070b3
BOOT0_JULY=d78511fbd62bf55c3f488552dbc573fb6a8c5285badfc3d2c0f0893c1f3cfa17
BOOT0_FEB=983657d09ed2548ba50687b8af719f04652b5fe1024ce33e34eb206e1a95a81e
mkdir -p $T
die() { echo "FAIL $*"; exit 1; }
ok() { echo "OK   $*"; }
h() { dd if=$DISK bs=512 skip=$1 count=$2 2>/dev/null | sha256sum | cut -c1-64; }
hf() { sha256sum "$1" | cut -c1-64; }
dropc() { sync; echo 3 > /proc/sys/vm/drop_caches 2>/dev/null; blockdev --flushbufs $DISK 2>/dev/null; }
gptstate() {
  hd=$(h 0 16); tl15=$(h 61472753 15); tl33=$(h 61472735 33)
  if [ "$hd" = $SHA_PLAN_HEAD ] && [ "$tl15" = $SHA_PLAN_TAIL ]; then echo planned
  elif [ "$hd" = $SHA_STOCK_HEAD ] && [ "$tl33" = $SHA_STOCK_TAIL ]; then echo stock
  else echo "other head=$hd tail15=$tl15 tail33=$tl33"; fi
}
pdev() {  # partition device by GPT name
  for p in /sys/block/$N/${N}p*; do
    [ "$(grep PARTNAME= $p/uevent | cut -d= -f2)" = "$1" ] && { echo /dev/${p##*/}; return; }
  done
}
identity() {
  [ "$(cat /sys/block/$N/size)" = $SECTORS ] || die "disk size $(cat /sys/block/$N/size)"
  [ "$(dd if=$DISK bs=1 skip=568 count=16 2>/dev/null | od -An -tx1 | tr -d ' \n')" = $GUID ] || die "disk GUID is not this projector's"
  ok "disk $DISK: size and GUID are this projector's"
}
fetch() {  # name -> $T/name.{gz,info} not kept: only the info file
  wget -q -O $T/$1.info $URL/$1.info || die "cannot fetch $URL/$1.info"
}
case "$1" in
check)
  identity
  echo "GPT  $(gptstate)"
  b0=$(dd if=$DISK bs=1024 skip=8 count=32 2>/dev/null | sha256sum | cut -c1-64)
  [ $b0 = $BOOT0_JULY ] && ok "boot0 copy A = July" || { [ $b0 = $BOOT0_FEB ] && ok "boot0 copy A = Feb" || die "boot0 copy A unknown $b0"; }
  for e in bootloader_a:573ea0538daeb06a bootloader_b:573ea0538daeb06a env_a:4ed40ba937cec89e env_b:4ed40ba937cec89e \
           boot_a:c85fd6124f40b0bd boot_b:c85fd6124f40b0bd vbmeta_a:a291bb7d8dc537b7 vbmeta_b:a291bb7d8dc537b7 \
           vendor_boot_b:a7dea2eb07d958ca dtbo_a:42d3f77f5db72d0f Reserve0_b:f891958675d6be5c; do
    n=${e%%:*}; want=${e##*:}; d=$(pdev $n); [ -n "$d" ] || die "no partition $n"
    [ "$(sha256sum $d | cut -c1-16)" = $want ] && ok "$n = backup-20261202" || die "$n differs from backup-20261202"
  done
  wget -q -O $T/ping $URL/MANIFEST && ok "PC server reachable: $(wc -l < $T/ping) payloads listed" || echo "WARN PC server not reachable at $URL"
  ;;
gpt)
  identity; s=$(gptstate)
  [ "$s" = planned ] && { ok "planned GPT already in place"; exit 0; }
  [ "$s" = stock ] || die "GPT is neither stock nor planned: $s"
  wget -q -O $T/gh.bin $URL/gpt-primary-lba0-15.bin && wget -q -O $T/gt.bin $URL/gpt-backup-lba61472753-61472767.bin || die "download"
  [ "$(hf $T/gh.bin)" = $SHA_PLAN_HEAD ] && [ "$(hf $T/gt.bin)" = $SHA_PLAN_TAIL ] || die "downloaded GPT files have wrong sha256"
  blockdev --setrw $DISK
  dd if=$T/gh.bin of=$DISK bs=512 seek=0 count=16 conv=fsync,notrunc 2>/dev/null
  dd if=$T/gt.bin of=$DISK bs=512 seek=61472753 count=15 conv=fsync,notrunc 2>/dev/null
  dropc; blockdev --setro $DISK
  [ "$(gptstate)" = planned ] && ok "planned GPT written and read back" || die "read-back: $(gptstate)"
  blockdev --rereadpt $DISK; sleep 1
  echo "PARTS $(grep -c "${N}p" /proc/partitions) (want 31); p27=$(grep PARTNAME= /sys/block/$N/${N}p27/uevent 2>/dev/null)"
  ;;
data)
  identity; [ "$(gptstate)" = planned ] || die "planned GPT not in place"
  blockdev --rereadpt $DISK 2>/dev/null; sleep 1
  wget -q -O $T/MANIFEST $URL/MANIFEST || die "PC server not reachable"
  for n in hy450_boot hy450_system hy450_vendor hy450_metadata hy450_userdata; do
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
  ok "data phase complete"
  ;;
restore)
  identity
  wget -q -O $T/sh.bin $URL/stock-lba0-15.bin && wget -q -O $T/st.bin $URL/stock-tail-lba61472735-61472767.bin || die "download"
  [ "$(hf $T/sh.bin)" = $SHA_STOCK_HEAD ] && [ "$(hf $T/st.bin)" = $SHA_STOCK_TAIL ] || die "stock files have wrong sha256"
  blockdev --setrw $DISK
  dd if=$T/sh.bin of=$DISK bs=512 seek=0 count=16 conv=fsync,notrunc 2>/dev/null
  dd if=$T/st.bin of=$DISK bs=512 seek=61472735 count=33 conv=fsync,notrunc 2>/dev/null
  dropc; blockdev --setro $DISK
  [ "$(gptstate)" = stock ] && ok "stock GPT restored" || die "read-back: $(gptstate)"
  blockdev --rereadpt $DISK; echo "PARTS $(grep -c "${N}p" /proc/partitions) (want 26)"
  ;;
*) echo "usage: sh inst.sh check|gpt|data|restore"; exit 2;;
esac
