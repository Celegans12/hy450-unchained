#!/bin/bash
# Media (Cedar/OMX/C2), audio HAL/effects, display/PQ files across builds.
O=<project>/re/newdrivers/media; mkdir -p $O
declare -A V S
V[ours]=~/ota-work/tree/july/vendor; S[ours]=~/ota-work/tree/july/system/system
V[h713may]=~/fwdl/hy300pro_h713_apctv/drv/tree/vendor_a; S[h713may]=~/fwdl/hy300pro_h713_apctv/drv/tree/system_a/system
V[h726jan]=~/fwdl/hy350max_20260113/work/tree/vendor_a; S[h726jan]=~/fwdl/hy350max_20260113/work/tree/system_a/system
V[h726apr]=~/fwdl/hy450max_mf/work/tree/vendor_a; S[h726apr]=~/fwdl/hy450max_mf/work/tree/system_a/system
for k in ours h713may h726jan h726apr; do
  echo "################ $k"
  echo "-- cedar/media libs"
  for f in $(find ${V[$k]}/lib ${V[$k]}/bin ${S[$k]}/lib -maxdepth 2 \( -iname 'libvdecoder*' -o -iname 'libcdc*' -o -iname 'libVE*' -o -iname 'libvencoder*' -o -iname 'libMemAdapter*' -o -iname 'libvideoengine*' -o -iname 'libaw*dec*' -o -iname 'libOmx*' -o -iname 'libstagefrighthw*' -o -iname '*codec2*' -o -iname '*c2*sunxi*' -o -iname '*media.c2*' -o -iname '*omx*service*' -o -iname 'libcdx*' -o -iname 'libawav1*' -o -iname 'libawvp9*' -o -iname 'libgoogle*' -o -iname 'libaw_*' -o -iname 'libvd*' \) -type f 2>/dev/null | sort); do
     echo " $(sha256sum $f|cut -c1-10) $(stat -c%s $f) ${f#$HOME/} :: $(strings -n 6 $f | grep -oE 'stable_v[0-9.]+|CedarC[-_ ]?v?[0-9.]+|branch[: ]+[A-Za-z0-9_.-]+|commit[: ]+[0-9a-f]{7,}|[A-Z][a-z]{2} [ 0-9][0-9] 20[0-9]{2}' | sort -u | head -4 | tr '\n' '|')"; done
  echo "-- media_codecs xml"; ls ${V[$k]}/etc/media_codecs*.xml ${V[$k]}/etc/*c2*.xml 2>/dev/null | xargs -n1 basename | tr '\n' ' '; echo
  for x in ${V[$k]}/etc/media_codecs.xml ${V[$k]}/etc/media_codecs_c2.xml ${V[$k]}/etc/media_codecs_sunxi*.xml; do [ -f $x ] && grep -oE 'name="[^"]+"' $x | grep -iE 'OMX|c2\.' | sort -u | tr '\n' ' '; done; echo
  echo "-- audio"
  for f in $(find ${V[$k]}/lib ${V[$k]}/lib/hw ${V[$k]}/lib/soundfx -maxdepth 1 \( -name 'audio.*.so' -o -iname 'libaw*audio*' -o -iname '*dolby*' -o -iname '*dts*' -o -iname 'libaudio*' -o -iname 'libeffect*' -o -iname 'lib*effect*' \) -type f 2>/dev/null | sort); do
     echo " $(sha256sum $f|cut -c1-10) $(stat -c%s $f) ${f#${V[$k]}/}"; done
  ls ${V[$k]}/lib/soundfx 2>/dev/null | tr '\n' ' '; echo
  echo "-- display/PQ"
  for f in $(find ${V[$k]} ${S[$k]}/lib -maxdepth 3 \( -iname 'libtvpq*' -o -iname 'libkeystone*' -o -iname 'libmips*' -o -iname '*.TSE' -o -iname 'tvpq.db' -o -iname 'pq_*.ini' -o -iname 'display.bin' -o -iname 'panel_config*.ini' -o -iname 'libpq*' -o -iname 'libdisplay*' \) -type f 2>/dev/null | sort); do
     echo " $(sha256sum $f|cut -c1-10) $(stat -c%s $f) ${f#$HOME/}"; done
done
