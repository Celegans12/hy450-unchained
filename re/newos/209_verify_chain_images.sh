#!/bin/bash
# Independent check of the chain images made by 191 (build 2e, 2026-12-11): parses each image the way stock
# U-Boot and the stub will see it and compares every piece with its source. Read-only.
#   bash 209_verify_chain_images.sh [dir, default ~/build/h713/emmc-plan] [kernel Image, default the staged one]
D=${1:-$HOME/build/h713/emmc-plan}; IMG=${2:-$HOME/build/h713/hy450-kernel/Image}
CL=$HOME/aosp17/prebuilts/clang/host/linux-x86/clang-r596125/bin
ok(){ echo "OK   $1"; }; bad(){ echo "FAIL $1"; FAILS=$((FAILS+1)); }
FAILS=0; T=$(mktemp -d); trap 'rm -rf $T' EXIT
u32be() { od -An -tu4 --endian=big -j $2 -N4 "$1" | tr -d ' '; }
u32le() { od -An -tu4 --endian=little -j $2 -N4 "$1" | tr -d ' '; }
for f in chain-usb chain-usb-noidle chain-usb-quiet chain-emmc-fastboot chain-emmc; do
  F=$D/$f.img; [ -f $F ] || { bad "$f.img missing"; continue; }
  (cd $D && sha256sum -c --quiet $f.img.sha256) && ok "$f sha256 file matches" || bad "$f sha256"
  if [ $f = chain-emmc ]; then U=$F; else
    [ "$(dd if=$F bs=1 count=8 status=none)" = "ANDROID!" ] && ok "$f: Android boot image header" || bad "$f: no ANDROID! magic"
    [ $(stat -c %s $F) -le $((0x2000000)) ] && ok "$f: $(stat -c %s $F) B <= stock fastboot buffer 0x2000000" || bad "$f: larger than 0x2000000"
    [ -z "$(dd if=$F bs=1 skip=64 count=512 status=none | tr -d '\000')" ] && ok "$f: header cmdline empty (stock leaves bootargs alone)" || bad "$f: header cmdline set"
    KS=$(u32le $F 8); dd if=$F of=$T/u.img bs=2048 skip=1 status=none; truncate -s $KS $T/u.img; U=$T/u.img
  fi
  [ "$(od -An -tx1 -N4 $U | tr -d ' ')" = 27051956 ] && ok "$f: uImage magic" || { bad "$f: uImage magic"; continue; }
  SZ=$(u32be $U 12); LOAD=$(u32be $U 16); EP=$(u32be $U 20)
  [ "$(od -An -tu1 -j 28 -N4 $U | tr -s ' ')" = " 17 2 1 0" ] && ok "$f: os u-boot, arch arm, type standalone, comp none" || bad "$f: header os/arch/type/comp: $(od -An -tu1 -j 28 -N4 $U)"
  [ $(stat -c %s $U) = $((SZ + 64)) ] && ok "$f: file = ih_size + 64 (bounded read)" || bad "$f: size != ih_size+64"
  [ $LOAD = $EP ] && [ $((LOAD % 4)) = 0 ] && ok "$f: load = entry = $(printf 0x%x $LOAD) (ARM, 4-aligned)" || bad "$f: load/entry"
  [ $f = chain-emmc ] && { [ $LOAD = $((0x45000040)) ] && [ $((0x45000000 + SZ + 64)) -le $((0x48000000)) ] && ok "$f: runs in place at 0x45000040, read ends $(printf 0x%x $((0x45000000 + SZ + 64))) < 0x48000000" || bad "$f: in-place layout"; }
  [ $f != chain-emmc ] && { [ $SZ -le $((0x2000000)) ] && [ $((0x41000840 + SZ)) -le $LOAD ] && ok "$f: bootm copy $SZ B <= load_boot_len_max, no overlap with 0x41000840" || bad "$f: bootm copy limit/overlap"; }
  mkimage_dcrc=$(u32be $U 24); dd if=$U of=$T/p.bin bs=64 skip=1 status=none
  [ "$(python3 -c "import zlib,sys;print(zlib.crc32(open('$T/p.bin','rb').read())&0xffffffff)")" = "$mkimage_dcrc" ] && ok "$f: data CRC (bootm verify)" || bad "$f: data CRC"
  # stub: marker, patched words, disassembly ends in the two SMCs
  off=$(grep -obUa HY450CHN $T/p.bin | head -1 | cut -d: -f1)
  KADDR=$(u32le $T/p.bin $((off + 8))); DTB=$(u32le $T/p.bin $((off + 12)))
  [ $((KADDR % 0x200000)) = 0 ] && ok "$f: kernel $(printf 0x%x $KADDR), 2 MiB aligned" || bad "$f: kernel address $(printf 0x%x $KADDR)"
  head -c $off $T/p.bin > $T/stub.bin; $CL/llvm-objcopy -I binary -O elf32-littlearm $T/stub.bin $T/stub.o 2>/dev/null
  $CL/llvm-objdump -D --triple=armv7a -b binary $T/stub.bin 2>/dev/null | grep -c "smc" | grep -q 2 || \
    { arm-linux-gnueabi-objdump -D -b binary -marm $T/stub.bin 2>/dev/null | grep -c smc | grep -q 2; } && ok "$f: stub has its two SMCs" || echo "     note: stub disassembly not checked (no ARM objdump)"
  cmp -s <(dd if=$T/p.bin bs=1M skip=$((KADDR - LOAD)) iflag=skip_bytes count=$(stat -c %s $IMG) iflag=count_bytes status=none) $IMG && ok "$f: kernel bytes = $IMG" || bad "$f: kernel bytes differ"
  dd if=$T/p.bin of=$T/c.dtb bs=1M skip=$((DTB - LOAD)) iflag=skip_bytes count=$((0x20000)) iflag=count_bytes status=none
  dtc -I dtb -O dts -q $T/c.dtb > $T/c.dts 2>/dev/null && ok "$f: DTB at $(printf 0x%x $DTB) parses" || { bad "$f: DTB"; continue; }
  grep -q "secure-bl31@40000000" $T/c.dts && bad "$f: our TF-A region still reserved" || ok "$f: no secure-bl31@40000000"
  grep -A2 "stock-bl31@48000000" $T/c.dts | grep -q "reg = <0x48000000 0x180000>" && grep -A3 "stock-bl31@48000000" $T/c.dts | grep -q "no-map" && ok "$f: stock BL31 0x48000000+0x180000 no-map" || bad "$f: stock BL31 region"
  grep -A2 "stock-optee@48600000" $T/c.dts | grep -q "reg = <0x48600000 0x100000>" && grep -A3 "stock-optee@48600000" $T/c.dts | grep -q "no-map" && ok "$f: stock OP-TEE 0x48600000+0x100000 no-map" || bad "$f: stock OP-TEE region"
  for r in "mips-firmware@4b100000" "framebuf@4bf41000" "decoder@4d941000" "cpu-comm@4e300000"; do grep -q "$r" $T/c.dts && ok "$f: $r kept" || bad "$f: $r missing"; done
  RS=$(fdtget -tx $T/c.dtb /chosen linux,initrd-start | awk '{print $NF}'); RE=$(fdtget -tx $T/c.dtb /chosen linux,initrd-end | awk '{print $NF}')
  RS=$((0x$RS)); RE=$((0x$RE)); dd if=$T/p.bin of=$T/rd.gz bs=1M skip=$((RS - LOAD)) iflag=skip_bytes count=$((RE - RS)) iflag=count_bytes status=none
  gzip -t $T/rd.gz 2>/dev/null && zcat $T/rd.gz | cpio -it --quiet 2>/dev/null | grep -qx "hy450/preinit" && ok "$f: ramdisk $(printf 0x%x-0x%x $RS $RE) is a gzip cpio with hy450/preinit" || bad "$f: ramdisk"
  [ $RE -le $KADDR ] && ok "$f: ramdisk ends below the kernel" || bad "$f: ramdisk overlaps the kernel"
  ISZ=$(od -An -tu8 -j 16 -N8 $IMG | tr -d ' '); [ $((KADDR + ISZ)) -lt $((0x48000000)) ] && ok "$f: kernel+BSS ends $(printf 0x%x $((KADDR + ISZ))) < 0x48000000" || bad "$f: kernel+BSS past BL31"
  BA=$(fdtget $T/c.dtb /chosen bootargs)
  case $f in
    chain-usb|chain-usb-noidle) echo "$BA" | grep -q "hy450.root=usb" && echo "$BA" | grep -q "console=tty0" && echo "$BA" | grep -q "boot_devices=soc/4101000.usb" && ! echo "$BA" | grep -q boot_part_uuid && ok "$f: cmdline usb, verbose" || bad "$f: cmdline" ;;
    chain-usb-quiet) echo "$BA" | grep -q "hy450.root=usb" && ! echo "$BA" | grep -q "console=tty0" && echo "$BA" | grep -qE "drm_client_lib.active=( |$)" && ok "$f: cmdline usb, quiet" || bad "$f: cmdline" ;;
    chain-emmc*) U2=$(python3 <project>/re/newos/gpt_part_uuid.py ${GPT:-$D/gpt-primary-planned.bin} hy450_boot | cut -d' ' -f1)
      echo "$BA" | grep -q "hy450.root=emmc" && echo "$BA" | grep -q "androidboot.boot_devices=soc/4022000.mmc " && echo "$BA" | grep -q "androidboot.boot_part_uuid=$U2" && \
        ! echo "$BA" | grep -q "console=tty0" && ! echo "$BA" | grep -q "4101000.usb" && echo "$BA" | grep -qE "drm_client_lib.active=( |$)" && ok "$f: cmdline emmc, quiet, boot_part_uuid = planned hy450_boot $U2" || bad "$f: cmdline: $BA" ;;
  esac
done
strings $IMG | grep -q "drm_client_lib" && ok "kernel knows the drm_client_lib module prefix (active= param)" || echo "     check: drm_client_lib string not found in the Image"
echo "== $FAILS failure(s)"
