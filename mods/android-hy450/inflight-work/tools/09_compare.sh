#!/bin/bash
# Compare check/seek results of a run with the baseline: total hash; for seek runs also whether the frames
# before the flush are a prefix of the baseline's (frames in flight at the flush are discarded) and whether
# every frame after the seek is identical.
W=$(cd "$(dirname "$0")/.." && pwd)
B=${2:-base}
for f in "$W/results/$1"/*.check "$W/results/$1"/*.seek; do
  b=$(basename "$f"); r="$W/results/$B/$b"; [ -f "$r" ] || continue
  x=$(grep '^HASH' "$r" | sed 's/.*total=//'); y=$(grep '^HASH' "$f" | sed 's/.*total=//')
  [ -n "$y" ] && [ "$x" = "$y" ] && v="SAME" || v="diff"
  case $b in *.seek)
    awk '/^SEEK/{exit} /^FRAME/{print $3, $4}' "$r" > /tmp/cmp_a; awk '/^SEEK/{exit} /^FRAME/{print $3, $4}' "$f" > /tmp/cmp_b
    na=$(wc -l < /tmp/cmp_a); nb=$(wc -l < /tmp/cmp_b)
    m=$(( na < nb ? na : nb )); head -n $m /tmp/cmp_a > /tmp/cmp_a2; head -n $m /tmp/cmp_b | cmp -s - /tmp/cmp_a2 && pre="prefix-ok" || pre="PREFIX-DIFF"
    awk '/^SEEK/{s=1;next} s&&/^FRAME/{print $3, $4}' "$r" > /tmp/cmp_a; awk '/^SEEK/{s=1;next} s&&/^FRAME/{print $3, $4}' "$f" > /tmp/cmp_b
    cmp -s /tmp/cmp_a /tmp/cmp_b && post="after-seek-identical($(wc -l < /tmp/cmp_b))" || post="AFTER-SEEK-DIFF"
    v="$v pre-flush $nb/$na frames $pre, $post" ;;
  esac
  echo "$b: $v"
done
