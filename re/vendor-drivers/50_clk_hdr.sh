#!/bin/bash
# Compare dt-binding id headers: public gk tree vs. stock kit, and list ids used by the public .c files but undefined in kit.
G=~/tools/bsp/gk; K=~/kbuild/kdir
for h in clock/sun50iw12-ccu.h reset/sun50iw12-ccu.h clock/sun50iw12-r-ccu.h reset/sun50iw12-r-ccu.h; do
  echo "=== $h"; diff <(grep -E '^#define' $G/include/dt-bindings/$h | awk '{print $2,$3}') <(grep -E '^#define' $K/include/dt-bindings/$h | awk '{print $2,$3}')
done
for f in ccu-sun50iw12.c ccu-sun50iw12-r.c; do
  echo "=== undefined ids used in $f"
  grep -oE '\b(CLK|RST)_[A-Z0-9_]+' $G/drivers/clk/sunxi-ng/$f | sort -u | while read i; do
    grep -qE "define\s+$i\b" $K/include/dt-bindings/clock/sun50iw12*.h $K/include/dt-bindings/reset/sun50iw12*.h $G/drivers/clk/sunxi-ng/*.h $K/include/linux/clk-provider.h || echo $i; done
done
ls -la $K/include/dt-bindings/clock/sun50iw12* ; md5sum $K/include/dt-bindings/*/sun50iw12* $G/include/dt-bindings/*/sun50iw12*
