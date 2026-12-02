set -e
W=~/ota-work; OLD=<project>/ota/old; OUT=<project>/ota/analysis
mkdir -p $W/tree/old $W/tree/new
for p in system vendor product; do
  for side in old new; do
    img=$OLD/${p}_a.img; [ $side = new ] && img=$W/new/$p.img
    d=$W/tree/$side/$p; rm -rf $d; mkdir -p $d
    debugfs -R "rdump / $d" $img >/dev/null 2>&1 || true
    (cd $d && find . -type f -print0 | sort -z | xargs -0 sha256sum) > $W/tree/$side.$p.sha
    (cd $d && find . -type l -printf '%p -> %l\n' | sort) > $W/tree/$side.$p.links
  done
  python3 - "$W/tree/old.$p.sha" "$W/tree/new.$p.sha" "$p" > $OUT/$p.filediff.txt <<'PY'
import sys
def load(f):
    d = {}
    for l in open(f):
        h, n = l.rstrip('\n').split('  ', 1); d[n] = h
    return d
o, n, p = load(sys.argv[1]), load(sys.argv[2]), sys.argv[3]
add = sorted(set(n) - set(o)); rem = sorted(set(o) - set(n))
chg = sorted(k for k in set(o) & set(n) if o[k] != n[k])
skip = ('.odex', '.vdex', '.oat', '.art', '.prof')
print(f'# {p}: {len(o)} old files, {len(n)} new; added {len(add)}, removed {len(rem)}, changed {len(chg)}')
for tag, lst in (('ADDED', add), ('REMOVED', rem), ('CHANGED', chg)):
    real = [x for x in lst if not x.endswith(skip)]
    print(f'## {tag} ({len(lst)}, {len(lst)-len(real)} compiled-code files not listed)')
    for x in real: print('  ' + x)
PY
  head -1 $OUT/$p.filediff.txt
done
diff <(cat $W/tree/old.*.links) <(cat $W/tree/new.*.links) > $OUT/symlinks.diff || true
echo "symlink changes: $(grep -c '^[<>]' $OUT/symlinks.diff)"
