T=~/ota-work/tree
for m in aic8800_fdrv aic8800_bsp; do
  echo "== $m"
  diff <(strings -n 6 $T/old/vendor/lib/modules/$m.ko | sort -u) <(strings -n 6 $T/new/vendor/lib/modules/$m.ko | sort -u) \
    | grep -E '^[<>]' | grep -vE 'vermagic|srcversion' | head -40
done
