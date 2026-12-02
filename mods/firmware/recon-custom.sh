T=~/ota-work/tree/new
echo "== boot control HAL / update_engine libs mentioning custom/env/Reserve0/boot0"
for f in $(ls $T/vendor/lib/hw/*boot* $T/vendor/bin/hw/*boot* $T/system/system/bin/update_engine $T/vendor/lib/*bootctrl* $T/vendor/lib/*boot_control* 2>/dev/null); do
  hits=$(strings -n 4 $f | grep -E '(^|[^a-z])(custom|Reserve0|boot0|toc1|env\.fex|u-boot\.fex|sunxi_flash|by-name|_a$|_b$)' | sort -u | head -25)
  [ -n "$hits" ] && { echo "--- $f"; echo "$hits"; }
done
echo "== update_engine strings about custom"
strings -n 5 $T/system/system/bin/update_engine | grep -iE 'custom|sunxi|allwinner|boot0|toc|fex|Reserve' | head -20
echo "== Reserve0 FAT contents"
command -v mdir >/dev/null || sudo -n apt-get install -y -qq mtools >/dev/null 2>&1 || true
if command -v mdir >/dev/null; then
  mdir -/ -i <project>/backup/partitions/Reserve0_a.img :: 2>&1 | head -30
else
  python3 - <<'PY'
import re
b=open('<project>/backup/partitions/Reserve0_a.img','rb').read()
print(sorted(set(m.decode() for m in re.findall(rb'[A-Z0-9_]{1,8} {0,7}[A-Z0-9]{3}(?=[\x00-\x3f])', b[:600000])))[:40])
PY
fi
