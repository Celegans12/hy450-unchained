# OTA v1b = v1 + a minimal "custom" entry (custom.zip containing only env.fex = our env_a),
# because Allwinner's CustomInstallRunnerAction fails the whole update when custom.zip is absent.
# OTA v1: vendor July 2025 stock (Projector.20250731.195040) for slot B.
# - boot: original July boot restored from androidpctv's Magisk image (salted digest == vendor vbmeta)
# - vendor_boot/dtbo/vbmeta*/system/vendor/product: vendor-signed July images (verity verified)
# - bootloader: July boot-resource (display MIPS data/logo); env + Reserve0: our current copies (user state)
# - custom.zip holds no boot0/u-boot/toc files: boot0/U-Boot are NOT touched
# max_timestamp = build time of this payload, so it is newer than any installed build.
set -e
X=<project>/vendor-fw/hy450-androidpctv/extracted
P=<project>/backup/partitions
A=~/ota-work/apctv
OUT=~/ota-work/ota-v1b
python3 <project>/mods/firmware/make-custom-zip.py $A/custom-envonly.zip
# pad boot-resource to the bootloader partition size (32 MiB)
python3 -c "
import sys; d=open('$X/boot-resource.fex','rb').read(); open('$A/bootloader_july.img','wb').write(d + b'\0'*(33554432-len(d)))"
python3 <project>/mods/firmware/gen_payload.py \
  --key <project>/mods/keys/testkey.pk8 --out $OUT --timestamp $(date +%s) \
  --dynamic-group sb:2139095040:system,vendor,product --snapshot \
  boot=$A/boot_july_stock.img vendor_boot=$X/vendor_boot.fex dtbo=$X/dtbo.fex \
  vbmeta=$X/vbmeta.fex vbmeta_system=$X/vbmeta_system.fex vbmeta_vendor=$X/vbmeta_vendor.fex \
  env=$P/env_a.img Reserve0=$P/Reserve0_a.img bootloader=$A/bootloader_july.img \
  system=$A/lp/system_a.img vendor=$A/lp/vendor_a.img product=$A/lp/product_a.img \
  custom=$A/custom-envonly.zip
echo "== paycheck"
cd ~/ota-tools/update_engine13/scripts && python3 paycheck.py -c --key ~/ota-tools/testkey.pub.pem -t full $OUT/payload.bin 2>&1 | grep -v rsautl | tail -3; echo "paycheck exit ${PIPESTATUS[0]}"
echo "== PC apply + compare"
rm -rf ~/ota-work/v1b-applied
python3 <project>/device-audit/apply_payload.py $OUT/update.zip ~/ota-work/v1b-applied 2>&1 | tail -2
declare -A SRC=([boot]=$A/boot_july_stock.img [vendor_boot]=$X/vendor_boot.fex [dtbo]=$X/dtbo.fex [vbmeta]=$X/vbmeta.fex \
  [vbmeta_system]=$X/vbmeta_system.fex [vbmeta_vendor]=$X/vbmeta_vendor.fex [env]=$P/env_a.img [Reserve0]=$P/Reserve0_a.img \
  [bootloader]=$A/bootloader_july.img [system]=$A/lp/system_a.img [vendor]=$A/lp/vendor_a.img [product]=$A/lp/product_a.img [custom]=$A/custom-envonly.zip)
for n in "${!SRC[@]}"; do cmp -s ~/ota-work/v1b-applied/$n.img ${SRC[$n]} && echo "  $n identical" || echo "  $n DIFFERS"; done
ls -l $OUT
