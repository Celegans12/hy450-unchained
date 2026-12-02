# OTA v1: vendor July 2025 stock (Projector.20250731.195040) for slot B.
# - boot: original July boot restored from androidpctv's Magisk image (salted digest == vendor vbmeta)
# - vendor_boot/dtbo/vbmeta*/system/vendor/product: vendor-signed July images (verity verified)
# - bootloader: July boot-resource (display MIPS data/logo); env + Reserve0: our current copies (user state)
# - no "custom" entry: boot0/U-Boot are NOT touched
# max_timestamp = build time of this payload, so it is newer than any installed build.
set -e
X=<project>/vendor-fw/hy450-androidpctv/extracted
P=<project>/backup/partitions
A=~/ota-work/apctv
OUT=~/ota-work/ota-v1
# pad boot-resource to the bootloader partition size (32 MiB)
python3 -c "
import sys; d=open('$X/boot-resource.fex','rb').read(); open('$A/bootloader_july.img','wb').write(d + b'\0'*(33554432-len(d)))"
python3 <project>/mods/firmware/gen_payload.py \
  --key <project>/mods/keys/testkey.pk8 --out $OUT --timestamp $(date +%s) \
  --dynamic-group sb:2139095040:system,vendor,product --snapshot \
  boot=$A/boot_july_stock.img vendor_boot=$X/vendor_boot.fex dtbo=$X/dtbo.fex \
  vbmeta=$X/vbmeta.fex vbmeta_system=$X/vbmeta_system.fex vbmeta_vendor=$X/vbmeta_vendor.fex \
  env=$P/env_a.img Reserve0=$P/Reserve0_a.img bootloader=$A/bootloader_july.img \
  system=$A/lp/system_a.img vendor=$A/lp/vendor_a.img product=$A/lp/product_a.img
echo "== paycheck"
cd ~/ota-tools/update_engine13/scripts && python3 paycheck.py -c --key ~/ota-tools/testkey.pub.pem -t full $OUT/payload.bin 2>&1 | grep -v rsautl | tail -3; echo "paycheck exit ${PIPESTATUS[0]}"
echo "== PC apply + compare"
rm -rf ~/ota-work/v1-applied
python3 <project>/device-audit/apply_payload.py $OUT/update.zip ~/ota-work/v1-applied 2>&1 | tail -2
declare -A SRC=([boot]=$A/boot_july_stock.img [vendor_boot]=$X/vendor_boot.fex [dtbo]=$X/dtbo.fex [vbmeta]=$X/vbmeta.fex \
  [vbmeta_system]=$X/vbmeta_system.fex [vbmeta_vendor]=$X/vbmeta_vendor.fex [env]=$P/env_a.img [Reserve0]=$P/Reserve0_a.img \
  [bootloader]=$A/bootloader_july.img [system]=$A/lp/system_a.img [vendor]=$A/lp/vendor_a.img [product]=$A/lp/product_a.img)
for n in "${!SRC[@]}"; do cmp -s ~/ota-work/v1-applied/$n.img ${SRC[$n]} && echo "  $n identical" || echo "  $n DIFFERS"; done
ls -l $OUT
