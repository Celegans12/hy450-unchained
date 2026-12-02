#!/bin/bash
# Build-test sunxi-dump (module.h force-included: late_initcall is only defined for MODULE via module.h)
# and platsmp (full output).
R=<project>/re/vendor-drivers
echo "== dump"
EXTRA_CFLAGS="-I~/tools/bsp/gk/include -include linux/module.h" bash $R/30_buildtest.sh dump drivers/soc/sunxi/sunxi-dump.c
echo "== platsmp (full 08_check output)"
bash <project>/mods/kernel/08_check.sh $R/src-reconstructed/build-test-platsmp 2>&1 | tail -15
