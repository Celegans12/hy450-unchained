#!/bin/bash
# GPU, Wi-Fi firmware, media/audio libs, PQ/display/TSE: Sep vs ours (+ Apr-2026 H726 aic firmware if present).
W=~/fwdl/h713_20250922_gd/work; J=~/ota-work/tree/july/vendor; S=$W/tree/vendor_a; A=~/fwdl/hy450max_mf/work/tree/vendor_a/etc/firmware
h(){ [ -f "$1" ] && sha256sum "$1" | cut -c1-12 || echo "-"; }
echo "== GPU / gralloc / hwc"
for f in lib/egl/libGLES_mali.so lib/hw/gralloc.ares.so lib/hw/hwcomposer.ares.so lib/hw/gralloc.default.so lib/libdrm.so; do echo "$f jul=$(h $J/$f) sep=$(h $S/$f)"; done
strings $S/lib/egl/libGLES_mali.so | grep -m2 -E 'r[0-9]+p[0-9]+-'
echo "== Wi-Fi firmware (jul | sep | apr26)"
(cd $S/etc/firmware && find . -type f | sort) | while read f; do a=$(h $J/etc/firmware/$f); b=$(h $S/etc/firmware/$f); c=$(h $A/$f); [ "$a" = "$b" ] && s=same || s=DIFF; echo "$f $a $b $c $s"; done | grep -iE 'aic|DIFF'
echo "-- aic_userconfig diff (jul->sep)"; diff $J/etc/firmware/aic_userconfig.txt $S/etc/firmware/aic_userconfig.txt
echo "-- d80 patch version strings sep"; strings $S/etc/firmware/aic8800d80/fw_patch_8800d80_u02.bin 2>/dev/null | grep git; strings $S/etc/firmware/aic8800dc/fw_patch_8800dc_u02.bin 2>/dev/null | grep git
echo "== media/audio (jul | sep)"
for f in lib/libcdc_base.so lib/libvdecoder.so lib/libvencoder.so lib/libOmxVdec.so lib/libOmxVenc.so lib/libOmxCore.so lib/libawh264.so lib/libawh265.so lib/libvideo.so lib/hw/audio.primary.ares.so lib/libtvpq.so bin/hw/tvserver lib/libkeystone.so lib/libmips.so lib/libtvserver.so; do echo "$f $(h $J/$f) $(h $S/$f)"; done
strings $S/lib/libvdecoder.so | grep -m3 -iE 'cedarc|v1\.[0-9]\.[0-9]|version'
echo "== PQ / tvconfig"
(cd $S/etc/tvconfig && find . -type f | sort) | while read f; do a=$(h $J/etc/tvconfig/$f); b=$(h $S/etc/tvconfig/$f); [ "$a" = "$b" ] || echo "DIFF $f $a $b"; done
for f in pq_factory_extern.ini panel_config/panel_config.ini audio_config.ini; do echo "-- diff $f"; diff <(tr -d '\r' < $J/etc/tvconfig/$f) <(tr -d '\r' < $S/etc/tvconfig/$f) | head -60; done
echo "== display mips"
cat > /tmp/h713sep_tse.py <<'PY'
import sys,struct,os,time,hashlib
for p in sys.argv[1:]:
    d=open(p,'rb').read()
    if d[:3]!=b'TSE': print(f'{os.path.basename(p):24s} sz={len(d)} sha={hashlib.sha256(d).hexdigest()[:10]}'); continue
    ts=struct.unpack_from('<I',d,10)[0]
    print(f'{os.path.basename(p):24s} sz={len(d):7d} sha={hashlib.sha256(d).hexdigest()[:10]} ts={time.strftime("%Y-%m-%d",time.gmtime(ts)) if 1.4e9<ts<2e9 else ts}')
PY
for t in $J $S; do echo "-- $t"; python3 -I /tmp/h713sep_tse.py $t/etc/display/mips/*; done
echo "-- display.bin strings (version/date)"; for t in $J $S; do strings -n 8 $t/etc/display/mips/display.bin | grep -E '20[12][0-9]|[Vv]er|V[0-9]+\.[0-9]' | head -5 | tr '\n' '|'; echo; done
echo "-- display_cfg diff"; diff $J/etc/display/mips/display_cfg.xml $S/etc/display/mips/display_cfg.xml | head
