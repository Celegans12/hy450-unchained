T=~/ota-work/tree
for m in aic8800_fdrv aic8800_bsp aic8800_btlpm mali_kbase sunxi_rfkill hall_sensor xvatouch; do
  for s in old new; do
    f=$T/$s/vendor/lib/modules/$m.ko
    printf '%-14s %s size=%-8s srcversion=%s vermagic=%s\n' $m $s $(stat -c %s $f) "$(modinfo -F srcversion $f 2>/dev/null)" "$(modinfo -F vermagic $f 2>/dev/null | cut -c1-40)"
  done
done
