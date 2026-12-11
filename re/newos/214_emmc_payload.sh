#!/bin/bash
# eMMC install over the RAM test (2026-12-11): payload files for the projector to pull over USB network.
# From the 2e image: hy450_boot/system/vendor; from the stick snapshot: metadata + userdata (userdata e2fsck'd and
# grown to fit hy450_userdata). Each payload: raw sha256 + .gz. Writes only under ~/build/h713/emmc-plan/payload.
set -euo pipefail
I=~/build/h713/hy450m-usb.img; P=${P:-~/build/h713/emmc-plan/payload}; mkdir -p $P
# Route B (2026-12-11): P=<dir> USERDATA_MB=25227 (whole-eMMC layout); default 20567 = the 2026-12-07 plan
USERDATA_MB=${USERDATA_MB:-20567}
[ "$(cut -c1-64 $I.sha256)" = e453ac83e5ddc6d532acd686380bc3e5de5f35b690755b08f319d891edf6d671 ] || { echo "image sha file differs"; exit 1; }
part() { sgdisk -p $I | awk -v n="$1" '$7==n {print $2, $3-$2+1}'; }
do_part() {  # name -> payload
  read s c < <(part $1); echo "== $1 start $s count $c"
  dd if=$I of=$P/$1.raw bs=512 skip=$s count=$c status=none
  head -c 1082 $P/$1.raw | tail -c 2 | od -An -tx1 | grep -q "53 ef" && echo "   ext4 ok" || { echo "   not ext4"; exit 1; }
}
if [ "${1:-image}" = image ]; then
  for n in hy450_boot hy450_system hy450_vendor; do do_part $n; done
else
  D=$(ls -d ~/build/h713/emmc-plan/stick-data-* | tail -1); echo "== stick data from $D"
  (cd $D && sha256sum -c SHA256SUMS)
  cp $D/hy450_metadata.img $P/hy450_metadata.raw
  cp --sparse=always $D/hy450_userdata.img $P/hy450_userdata.raw
  e2fsck -fy $P/hy450_userdata.raw | tail -2
  resize2fs $P/hy450_userdata.raw ${USERDATA_MB}M | tail -1
  e2fsck -fn $P/hy450_userdata.raw | tail -1
fi
cd $P
for f in *.raw; do
  [ -f ${f%.raw}.gz ] && [ ${f%.raw}.gz -nt $f ] && continue
  echo "$(sha256sum < $f | cut -c1-64) $(stat -c %s $f) ${f%.raw}" > ${f%.raw}.info
  gzip -1 -c $f > ${f%.raw}.gz; echo "   $(cat ${f%.raw}.info) gz $(stat -c %s ${f%.raw}.gz)"
done
echo done
