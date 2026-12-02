for IMG in ~/fwdl/hy350max_h713_apctv/x/HY350_MAX_H713.img ~/fwdl/hy350max_20260113/update.img; do
  echo "######## $IMG  ($(stat -c%s $IMG) bytes)"
  sha256sum "$IMG" | cut -c1-16
  O=$(dirname $IMG)/ex; mkdir -p $O
  python3 -I <project>/device-audit/awimg_list.py "$IMG" "$O" sunxi_version.fex sys_config.fex sunxi.fex super.fex >/dev/null 2>&1
  ls $O
  echo "-- version:"; strings $O/sunxi_version.fex 2>/dev/null
  echo "-- board strings:"; strings $O/sunxi.fex | grep -iE 'h7[0-9][0-9]|tuna|sun50iw|sun55iw|board' | sort -u | head -8
  echo "-- build props:"; strings -n 12 $O/super.fex | grep -E '^ro\.(build\.(display\.id|fingerprint|version\.(release|security_patch|incremental)|date)|product\.(board|device|name|model)|board\.platform|hardware)=' | sort -u | head -30
done
