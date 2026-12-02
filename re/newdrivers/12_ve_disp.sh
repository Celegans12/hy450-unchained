#!/bin/bash
# VE hardware IDs, Codec2 deps, display/TSE in boot-resource, audio HAL deps.
A=<project>/device-audit
OV=~/ota-work/tree/july/vendor; NV=~/fwdl/hy450max_mf/work/tree/vendor_a; NS=~/fwdl/hy450max_mf/work/tree/system_a/system
echo "== libVE / libcdc_base IC/VE strings"
for f in $OV/lib/libVE.so $NV/lib/libVE.so $OV/lib/libcdc_base.so $NV/lib/libcdc_base.so; do echo "-- $f"; strings -n 4 $f | grep -iE 'sun[0-9]+iw|0x1[0-9a-f]{3}|ic version|ve version|IC_VERSION|ve_version|H7[0-9]{2}|ares|hermes|/dev/cedar|/dev/' | sort -u | head -15 | tr '\n' '|'; echo; done
echo "== sunxi-ve module strings (ours vs apr)"
for m in ~/ota-work/vendorlibs/lib/modules/sunxi-ve.ko $(find ~/fwdl/hy450max_mf/work/tree/vendor_dlkm_a ~/fwdl/hy450max_mf/drv/img/vbrd -name 'sunxi-ve.ko' -o -name 'google-ve.ko' -o -name '*av1*.ko' | head -3); do echo "-- $m"; strings -n 5 $m | grep -iE 'compatible|allwinner,|sunxi-cedar|cedar_dev|cedar_go|ve_version|version' | sort -u | head -8 | tr '\n' '|'; echo; done
echo "== DT ve nodes"; for d in h713may h726apr; do echo "-- $d"; grep -nE 'compatible = "allwinner,sunxi-cedar|compatible = "allwinner,sunxi-google|cedar|av1' <project>/re/newdrivers/gpu/dt_$d.dts | head -8; done
echo "== codec2 deps (apr)"
for f in $NV/lib/libcodec2_hw_common.so $NV/lib/libcodec2_hw_hevcdec.so $NV/lib/libawcodec2_vndk.so $(ls $NV/bin/hw/*c2* $NV/bin/hw/*codec2* 2>/dev/null); do echo "-- ${f#$NV/}: $(readelf -d $f | awk '/NEEDED/{print $NF}' | tr -d '[]' | tr '\n' ' ')"; done
ls $NV/bin/hw | grep -iE 'c2|codec|media|omx'; ls $NV/etc/init | grep -iE 'c2|codec|media|omx'
echo "== vintf c2 manifest"; grep -rl -E 'media.c2' $NV/etc/vintf 2>/dev/null | head; grep -rh -A3 'media.c2' $NV/etc/vintf 2>/dev/null | head -12
echo "== audio HAL deps"
for f in $OV/lib/hw/audio.primary.ares.so $NV/lib/hw/audio.primary.hermes.so; do echo "-- $f: $(readelf -d $f | awk '/NEEDED/{print $NF}' | tr -d '[]' | tr '\n' ' ')"; done
echo "== audio configs"; ls $OV/etc | grep -iE 'audio|effect'; echo; ls $NV/etc | grep -iE 'audio|effect'
echo "== display/PQ files H726 (vendor+system+product)"
find ~/fwdl/hy450max_mf/work/tree -iname '*.TSE' -o -iname 'display.bin' -o -iname 'libkeystone*' -o -iname 'libmips*' -o -iname 'panel_config*' -o -iname '*tvpq*' -o -iname 'pq_*' -o -iname '*vs_display*' -o -iname 'libvs*' 2>/dev/null | sed "s|$HOME/||" | head -30
echo "== boot-resource contents"
for d in hy300pro_h713_apctv hy450max_mf; do
  I=~/fwdl/$d/drv/img; IMG=$( [ $d = hy450max_mf ] && echo ~/fwdl/hy450max_mf/HY450MAX_Root.img || echo "$HOME/fwdl/hy300pro_h713_apctv/x/Magcubic HY300 Pro Allwinner H713.img" )
  [ -f $I/boot-resource.fex ] || python3 -I $A/awimg_list.py "$IMG" $I boot-resource.fex >/dev/null
  rm -rf $I/bres; mkdir -p $I/bres; mcopy -s -n -i $I/boot-resource.fex ::/ $I/bres/ 2>/dev/null || 7z x -y -o$I/bres $I/boot-resource.fex >/dev/null
  echo "-- $d"; (cd $I/bres; find . -type f | sort | while read f; do echo "  $(sha256sum "$f" | cut -c1-10) $(stat -c%s "$f") $f"; done) | grep -viE 'bmp$|\.png$' | head -60
done
# ours boot-resource from backup?
ls ~/ota-work/ | head -30
