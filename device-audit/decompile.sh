# Decompile old+new versions of every changed APK/JAR, then diff the Java sources.
W=~/ota-work; T=$W/tree; J=~/ota-tools/jadx/bin/jadx; D=$W/jadx; OUT=<project>/ota/analysis/code
mkdir -p $D $OUT
list=$(grep -hE '\.(apk|jar)$' <project>/ota/analysis/{system,product}.filediff.txt | sed 's/^ *//' | grep -v framework-res.apk)
echo "$list" > $OUT/targets.txt
for rel in $list; do
  part=system; [ -e "$T/old/product/$rel" ] && part=product
  name=$(basename "$rel" | sed 's/\.[a-z]*$//')
  for side in old new; do
    f=$T/$side/$part/$rel
    [ -e "$f" ] || continue
    if ! unzip -l "$f" 2>/dev/null | grep -q 'classes.*\.dex'; then echo "$name: no dex (odexed) in $side"; continue; fi
    [ -d $D/$side/$name ] || timeout 1200 $J -q -j 4 --deobf-min 2 --show-bad-code -d $D/$side/$name "$f" >/dev/null 2>&1
  done
  if [ -d $D/old/$name/sources ] && [ -d $D/new/$name/sources ]; then
    diff -ruN $D/old/$name $D/new/$name > $OUT/$name.diff 2>/dev/null
    echo "$name: $(grep -c '^diff ' $OUT/$name.diff) files differ, +$(grep -c '^+[^+]' $OUT/$name.diff)/-$(grep -c '^-[^-]' $OUT/$name.diff) lines"
  fi
done
