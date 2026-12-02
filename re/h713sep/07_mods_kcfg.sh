#!/bin/bash
# Modules (vendor + vendor_boot): vermagic, version, srcversion Sep vs July; kernel config diff; ueventd modes.
W=~/fwdl/h713_20250922_gd/work; O=<project>/re/h713sep/out; J=~/ota-work/tree/july
JV=$J/vendor/lib/modules; SV=$W/tree/vendor_a/lib/modules
echo "== vermagic"; modinfo -F vermagic $JV/mali_kbase.ko $SV/mali_kbase.ko
{ for m in $(ls $SV); do
 sa=$(modinfo -F srcversion $JV/$m 2>/dev/null); sb=$(modinfo -F srcversion $SV/$m 2>/dev/null)
 va=$(modinfo -F version $JV/$m 2>/dev/null); vb=$(modinfo -F version $SV/$m 2>/dev/null)
 [ "$sa" = "$sb" ] && s=srcsame || s=SRCDIFF; echo "$m $s ver[$va|$vb]"; done
 echo "-- vendor_boot"
 for m in $(cd $W/ex/vbrd && find . -name '*.ko'); do b=$(basename $m); a=$(find $W/jul/vbrd ~/ota-work/fanmod/vb/x/lib/modules -name $b | head -1)
  sa=$(modinfo -F srcversion $a 2>/dev/null); sb=$(modinfo -F srcversion $W/ex/vbrd/$m); [ "$sa" = "$sb" ] && s=srcsame || s=SRCDIFF
  echo "$b $s vermagic=$(modinfo -F vermagic $W/ex/vbrd/$m | cut -d' ' -f1)"; done
} > $O/07_modules.txt; cat $O/07_modules.txt
echo "== jul image vendor_boot vs our fanmod vb modules"; for f in $W/jul/vbrd/lib/modules/*.ko; do cmp -s $f ~/ota-work/fanmod/vb/x/lib/modules/$(basename $f) && echo "same $(basename $f)" || echo "DIFF $(basename $f)"; done
echo "== julyx/vendorlibs vs tree/july modules identical?"; for f in $JV/*.ko; do cmp -s $f ~/ota-work/vendorlibs/lib/modules/$(basename $f) || echo "DIFF $(basename $f)"; done | head
echo "== version strings in key modules (driver-internal)"
for m in mali_kbase aic8800_fdrv aic8800_bsp aic8800_btlpm cpu_comm_dev demux_dev hidtvreg_dev tvutils decd snd_alsa_trid vs_io_helper ge2d_dev bufmem_dev; do
 for t in $JV $SV; do f=$t/$m.ko; [ -f $f ] || continue
  printf '%-14s %-4s %s\n' $m $([ $t = $JV ] && echo jul || echo sep) "$(strings -n 6 $f | grep -iE 'r[0-9]+p[0-9]|vI|_VERSION|version[ :=]|20[12][0-9][01][0-9][0-3][0-9]|v[0-9]+\.[0-9]+\.[0-9]+' | grep -vE '^%|srcversion=|vermagic' | sort -u | head -4 | tr '\n' '|')"; done; done
echo "== stripped-text compare (.text sections hash) for SRCDIFF candidates"
for m in $(awk '$2=="SRCDIFF"{print $1}' $O/07_modules.txt | grep ko$); do a=$(objcopy -O binary -j .text $JV/$m /dev/stdout 2>/dev/null | sha256sum | cut -c1-10); b=$(objcopy -O binary -j .text $SV/$m /dev/stdout 2>/dev/null| sha256sum | cut -c1-10); echo "$m text $a $b"; done
echo "== kernel config"
for d in ex jul; do python3 -I - $W/$d/kernel $W/$d/kernel.config <<'PY'
import sys,zlib
b=open(sys.argv[1],'rb').read(); i=b.find(b'IKCFG_ST')+8; e=b.find(b'IKCFG_ED',i)
open(sys.argv[2],'wb').write(zlib.decompressobj(31).decompress(b[i:e])); print('cfg ok',sys.argv[2])
PY
done
cmp $W/jul/kernel.config <project>/re/kernel/july.config && echo "jul cfg == re/kernel/july.config"
diff <(grep CONFIG_ $W/jul/kernel.config | sort) <(grep CONFIG_ $W/ex/kernel.config | sort) > $O/07_kconfig.diff; echo "kconfig diff lines: $(wc -l < $O/07_kconfig.diff)"; cat $O/07_kconfig.diff
echo "== ueventd modes"
for t in $J/vendor/ueventd.rc $W/tree/vendor_a/ueventd.rc; do echo "-- $t"; grep -E 'hidtvreg|sunxi_memremap|cpu_comm|demux|cedar_dev|mmcblk0|video0|sid_efuse|ion|mali|ge2d|tvtop|dmx|hdmi|/dev/(i2c|spi)' $t; done
diff $J/vendor/ueventd.rc $W/tree/vendor_a/ueventd.rc
