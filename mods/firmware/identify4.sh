X=<project>/vendor-fw/hy450-androidpctv/extracted
W=~/ota-work/apctv; A=~/ota-tools/avb/avbtool.py; V=<project>/device-audit/verity_root.py
echo "== vbmeta signatures (vendor key) valid?"
for v in vbmeta vbmeta_system vbmeta_vendor; do
  python3 $A verify_image --image $X/$v.fex 2>&1 | grep -iE 'verif|error|mismatch|OK' | head -2 | sed "s/^/$v: /"
done
echo "== dm-verity roots of system/vendor/product vs signed descriptors"
python3 $A info_image --image $X/vbmeta_system.fex | awk '/Hashtree descriptor/{f=1} f&&/Image Size|Salt|Root Digest|Partition Name/{print}'
python3 $A info_image --image $X/vbmeta_vendor.fex | awk '/Hashtree descriptor/{f=1} f&&/Image Size|Salt|Root Digest|Partition Name/{print}'
python3 $A info_image --image $X/vbmeta.fex | awk '/Hashtree descriptor/{f=1} f&&/Image Size|Salt|Root Digest|Partition Name/{print}'
for p in system vendor product; do
  d=$( { python3 $A info_image --image $X/vbmeta_system.fex; python3 $A info_image --image $X/vbmeta_vendor.fex; python3 $A info_image --image $X/vbmeta.fex; } | awk -v P=$p '/Hashtree descriptor/{h=1} h&&/Image Size/{sz=$3} h&&/Salt/{s=$2} h&&/Root Digest/{r=$3} h&&/Partition Name/{if($3==P){print sz, s, r; exit}}')
  set -- $d
  got=$(python3 $V $W/lp/${p}_a.img $(( $1 / 4096 )) $2 sha1)
  [ "$got" = "$3" ] && echo "  $p: verity root MATCHES signed vbmeta (unmodified vendor build)" || echo "  $p: MISMATCH (got $got expected $3)"
done
echo "== boot hash vs vbmeta HASH descriptor (Magisk changed boot, so expect mismatch)"
python3 $A info_image --image $X/vbmeta.fex | grep -A6 'Hash descriptor' | grep -E 'Image Size|Partition Name|Digest' | head -9
echo "== vmlinux.fex tar contents"
tar -tvf $W/vmlinux | head
