cd ~/ota-work
O=<project>/re/febjuly/out
: > $O/services_may_july.diff
grep -o 'sources/[^ ]*\.java' $O/services_may_july.list | sort -u | while read f; do
  d=$(diff -w <(grep -v '^\s*/\*\|^\s*//\|^import' jadx/new/services/$f) <(grep -v '^\s*/\*\|^\s*//\|^import' julyx/fwjadx/services/$f))
  n=$(echo "$d" | grep -c '^[<>]')
  echo "$n $f"
  echo "#### $f" >> $O/services_may_july.diff; echo "$d" >> $O/services_may_july.diff
done
