B=<project>/backup/partitions
O=<project>/ota/old
python3 <project>/device-audit/apply_payload.py \
  <project>/ota/h716m-HY450-en-public-202502271129-202505231209.zip ~/ota-work/new \
  system=$O/system_a.img vendor=$O/vendor_a.img product=$O/product_a.img \
  boot=$B/boot_a.img vendor_boot=$B/vendor_boot_a.img dtbo=$B/dtbo_a.img \
  vbmeta=$B/vbmeta_a.img vbmeta_system=$B/vbmeta_system_a.img vbmeta_vendor=$B/vbmeta_vendor_a.img
