# OTA v0: exact copy of the current stock slot A (Projector.20250227.112138), as a full
# testkey-signed payload. Includes env/Reserve0/bootloader so slot B is complete.
# custom = custom-july.zip: keeps the July bootloader + our env/Reserve0 (Allwinner's custom
# step burns boot0/U-Boot on every OTA and rejects updates without it).
set -e
P=<project>/backup/partitions
O=<project>/ota/old
OUT=~/ota-work/ota-v0
python3 <project>/mods/firmware/gen_payload.py \
  --key <project>/mods/keys/hy450-ota.pk8 --out $OUT --timestamp $(date +%s) \
  --dynamic-group sb:2139095040:system,vendor,product --snapshot \
  boot=$P/boot_a.img vendor_boot=$P/vendor_boot_a.img dtbo=$P/dtbo_a.img \
  vbmeta=$P/vbmeta_a.img vbmeta_system=$P/vbmeta_system_a.img vbmeta_vendor=$P/vbmeta_vendor_a.img \
  env=$P/env_a.img Reserve0=$P/Reserve0_a.img bootloader=$P/bootloader_a.img \
  system=$O/system_a.img vendor=$O/vendor_a.img product=$O/product_a.img \
  custom=$HOME/ota-work/apctv/custom-july.zip
ls -l $OUT
cd ~/ota-tools/update_engine13/scripts && python3 paycheck.py -c --key ~/ota-tools/hy450-ota.pub.pem -t full $OUT/payload.bin 2>&1 | grep -v rsautl | tail -2
echo "paycheck exit ${PIPESTATUS[0]}"
