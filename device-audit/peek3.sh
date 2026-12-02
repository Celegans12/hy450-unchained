T=~/ota-work/tree
echo "##### audio_policy (context)"; diff -u $T/old/vendor/etc/audio_policy_configuration.xml $T/new/vendor/etc/audio_policy_configuration.xml | head -80
echo "##### active (uncommented) codecs, vendor media_codecs.xml"
for s in old new; do
  python3 - $T/$s/vendor/etc/media_codecs.xml $s <<'PY'
import re,sys
x=open(sys.argv[1],encoding='utf-8',errors='replace').read()
x=re.sub(r'<!--.*?-->','',x,flags=re.S)
names=re.findall(r'<MediaCodec\s+name="([^"]+)"\s+type="([^"]+)"',x)
print(sys.argv[2], len(names), sorted(set(t for n,t in names)))
PY
done
echo "##### active codecs, swcodec apex media_codecs.xml"
for s in old new; do
  python3 - $T/$s/system/system/apex/com.android.media.swcodec/etc/media_codecs.xml $s <<'PY'
import re,sys
x=open(sys.argv[1],encoding='utf-8',errors='replace').read()
x=re.sub(r'<!--.*?-->','',x,flags=re.S)
names=re.findall(r'<MediaCodec\s+name="([^"]+)"\s+type="([^"]+)"',x)
print(sys.argv[2], len(names), sorted(n for n,t in names))
PY
done
echo "##### kernel versions"
for s in old new; do f=<project>/backup/partitions/boot_a.img; [ $s = new ] && f=~/ota-work/new/boot.img
  python3 -c "
import sys,re,gzip,lzma
b=open('$f','rb').read()
m=re.search(rb'Linux version [ -~]{10,200}',b)
print('$s', m.group(0).decode() if m else 'compressed kernel (no plain string)')"
done
echo "##### lib version strings"
for l in vendor/lib/libawh265.so vendor/lib/hw/hdmi_cec.ares.so vendor/lib/libbt-xradio.so vendor/lib/modules/aic8800_fdrv.ko; do
  p=${l%%/*}; r=${l#*/}
  for s in old new; do echo "$s $l: $(strings -n 8 $T/$s/$p/$r | grep -iE 'version|v[0-9]+\.[0-9]+\.[0-9]|20[12][0-9][01][0-9][0-3][0-9]|vermagic' | head -3 | tr '\n' ' | ')"; done
done
