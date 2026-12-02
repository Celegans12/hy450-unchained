set -e
V=~/ota-work/ota-v0; P=<project>/backup/partitions; O=<project>/ota/old
echo "== 1) AOSP paycheck (structure + metadata/payload signatures vs AOSP testkey)"
cd ~/ota-tools/update_engine13/scripts
python3 paycheck.py -c --key ~/ota-tools/testkey.pub.pem -t full $V/payload.bin 2>&1 | tail -8
echo "paycheck exit: ${PIPESTATUS[0]}"
echo "== 2) wrong key must FAIL (sanity)"
openssl x509 -in <project>/mods/keys/platform.x509.pem -pubkey -noout > /tmp/platform.pub.pem
python3 paycheck.py -c --key /tmp/platform.pub.pem -t full $V/payload.bin 2>&1 | tail -2 || true
echo "== 3) apply payload on PC and compare with the backup images"
rm -rf ~/ota-work/v0-applied
# python3 <project>/device-audit/apply_payload.py $V/update.zip ~/ota-work/v0-applied 2>&1 | tail -14
# for n in boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor env Reserve0 bootloader; do
#   cmp -s ~/ota-work/v0-applied/$n.img $P/${n}_a.img && echo "  $n identical to backup" || echo "  $n DIFFERS"
# done
# for n in system vendor product; do
#   cmp -s ~/ota-work/v0-applied/$n.img $O/${n}_a.img && echo "  $n identical to backup" || echo "  $n DIFFERS"
# done
