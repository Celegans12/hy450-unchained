V=~/ota-work/apctv/lp/vendor_a.img; O=~/ota-work/vendorlibs; mkdir -p $O
cd $O && debugfs -R "rdump /lib $O" $V >/dev/null 2>&1; debugfs -R "rdump /bin $O" $V >/dev/null 2>&1
echo "== files containing the '>>> ' prompt string"
grep -rl --binary-files=binary -F '>>> ' $O 2>/dev/null | head
for f in $(grep -rl -F '>>> ' $O 2>/dev/null | head -3); do
  echo "===== $f"; strings -n 4 $f | grep -iE 'help|usage|cmd|command|set|get|dump|shell|exec|system|popen|>>>|port|listen|debug' | grep -vE '^_Z' | sort -u | head -60
done
