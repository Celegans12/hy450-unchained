#!/bin/bash
# Build the HY450 eMMC U-Boot role (route B, 2026-12-11): mainline/build/uboot-hy450-emmc
#   spl/sunxi-spl.bin -> eMMC LBA 0x10 (byte 0x2000), u-boot.itb -> eMMC sector 0x800 (1 MiB)
# Checks the merged .config kept the fragment's settings and that the SPL fits before LBA 0x100 (vendor boot0 B).
set -o pipefail
cd ~/build/h713
podman start h713-build >/dev/null
r=${R:-hy450emmcgate}   # default since 2026-12-11: the power-gate build (verified); R=hy450emmc OUT=hy450-emmc for the gate-free one
cp <project>/mods/mainline-hy450/u-boot/configs/fragments/h713_$r.config \
   mainline/external/u-boot/configs/fragments/h713_$r.config
sed -i 's/\r$//' mainline/external/u-boot/configs/fragments/h713_$r.config
O=mainline/build/uboot-${OUT:-hy450-emmc-gate}
rm -rf $O
# Same build timestamp as the FEL hy450test SPL (2026-12-07 22:14:48 UTC): then its bytes are directly comparable
SDE=${SOURCE_DATE_EPOCH:-$(date -u -d "2026-12-07 22:14:48" +%s)}
podman exec -e SOURCE_DATE_EPOCH=$SDE -w /work h713-build bash -c "mainline/build/uboot-build.sh /work/$O hy450 $r" > mainline/build/log-uboot-$r.txt 2>&1
echo "== build rc=$?"; tail -2 mainline/build/log-uboot-$r.txt
C=$O/.config
echo "== config"
for s in ENV_IS_NOWHERE CMD_GPIO CMD_POWEROFF EFI_VARIABLE_NO_STORE H713_MIPS_BOOT H713_POWERON_LIGHT_FAN SUPPORT_EMMC_BOOT; do
  grep -q "^CONFIG_$s=y" $C && echo -n "$s:y " || echo -n "$s:MISSING "; done; echo
for s in ENV_IS_IN_MMC ENV_IS_IN_FAT CMD_SAVEENV H713_POWER_GATE H713_VENDOR_CHAINLOAD H713_SPL_FORCE_MMC FASTBOOT_FLASH CMD_USB_MASS_STORAGE USB_FUNCTION_MASS_STORAGE; do
  grep -q "^CONFIG_$s=y" $C && echo -n "$s:ON " || echo -n "$s:off "; done; echo
grep -E "^CONFIG_(SYS_MMCSD_RAW_MODE_U_BOOT_SECTOR|SYS_MMCSD_RAW_MODE_U_BOOT_DATA_PART_OFFSET|BOOTDELAY|BOOTCOMMAND|SPL_MAX_SIZE|DRAM_CLK|DEFAULT_DEVICE_TREE)=" $C
echo "== outputs"
tail -c +32769 $O/u-boot-sunxi-with-spl.bin > $O/u-boot.itb; head -c 32768 $O/u-boot-sunxi-with-spl.bin | cmp - $O/spl/sunxi-spl.bin && echo "combined = SPL(32K) + u-boot.itb"
ls -la $O/spl/sunxi-spl.bin $O/u-boot.itb $O/u-boot-sunxi-with-spl.bin
echo "SPL vs FEL hy450test SPL: $(cmp -l $O/spl/sunxi-spl.bin mainline/build/uboot-hy450-test/spl/sunxi-spl.bin | wc -l) differing bytes"
spl=$(stat -c %s $O/spl/sunxi-spl.bin)
[ $((0x2000 + spl)) -le $((0x20000)) ] && echo "SPL $spl bytes: ends at $(printf 0x%x $((0x2000 + spl))) (< 0x20000, vendor boot0 B untouched)" || echo "SPL TOO BIG: $spl"
head -c 8 $O/spl/sunxi-spl.bin | od -An -c | head -1
itb=$(stat -c %s $O/u-boot.itb)
[ $((0x100000 + itb)) -le $((0x600000)) ] && echo "u-boot.itb $itb bytes: ends at $(printf 0x%x $((0x100000 + itb))) (< secure storage 0x600000)" || echo "ITB TOO BIG: $itb"
echo "== TF-A in the build"; sha256sum mainline/build/out/bl31.bin | cut -c1-16; ls -la --time-style=+%F_%H:%M mainline/build/out/bl31.bin
strings mainline/build/out/bl31.bin | grep -iE "^v2\.|BL31: v|Built :" | head -3
grep -aob "$(head -c 64 mainline/build/out/bl31.bin | od -An -tx1 | tr -d ' \n' | cut -c1-16 | sed 's/../\\x&/g')" $O/u-boot.itb >/dev/null && echo "bl31 bytes found in u-boot.itb" || echo "bl31 head not found verbatim in u-boot.itb (check)"
strings $O/u-boot.itb | grep -E "^bootcmd=" | head -1
(cd $O && sha256sum spl/sunxi-spl.bin u-boot.itb | tee SHA256SUMS)
