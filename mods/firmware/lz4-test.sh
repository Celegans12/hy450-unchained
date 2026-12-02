cd ~/ota-work/apctv
lz4 --version
ORIG=kernel0523/ramdisk.img
for opt in "-l -12 --favor-decSpeed" "-l -12" "-l -9" "-l -1" "-l"; do
  lz4 $opt -c ramdisk0523.cpio 2>/dev/null > /tmp/t.lz4
  if cmp -s /tmp/t.lz4 $ORIG; then echo "MATCH: $opt"; else echo "no:    $opt ($(stat -c %s /tmp/t.lz4) vs $(stat -c %s $ORIG))"; fi
done
# re-serialise the stock cpio through our writer (no Magisk) to test the cpio writer itself
python3 - <<'PY'
import subprocess, sys
sys.argv = ['x']
src = open('ramdisk0523.cpio', 'rb').read()
exec(open('<project>/mods/firmware/unmagisk_boot.py').read().split('ents = parse(cpio)')[0].split('cpio = subprocess.run')[0].replace('src, dst = sys.argv[1], sys.argv[2]', 'pass').replace("b = bytearray(open(src, 'rb').read())", 'b=bytearray(8192)'))
PY
python3 - <<'PY'
import re
s = open('<project>/mods/firmware/unmagisk_boot.py').read()
ns = {}
code = s[s.index('def parse'):s.index('ents = parse(cpio)')] + s[s.index('def write'):s.index('newcpio = write(orig)')]
exec(code, ns)
c = open('ramdisk0523.cpio', 'rb').read()
e = ns['parse'](c)
w = ns['write'](e)
print('cpio writer reproduces stock 0523 cpio exactly:', w == c, len(w), len(c))
if w != c:
    i = next(k for k in range(min(len(w), len(c))) if w[k] != c[k]); print('first diff at', i, w[i-40:i+20], c[i-40:i+20])
PY
