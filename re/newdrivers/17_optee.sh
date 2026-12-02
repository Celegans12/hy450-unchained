#!/bin/bash
for p in ~/ota-work/re-display/bp/boot_package.fex ~/fwdl/hy450max_mf/drv/img/boot_package.fex; do echo "== $p"; strings -n 5 $p | grep -B2 -A2 -E '^4\.0\.0$|^3\.7\.0|^1\.2\.3$|16dc8362|v2\.[0-9]+' | head -30; strings -n 8 $p | grep -iE 'optee|tee_|arisc version|v2\.[0-9]\(' | sort -u | head -8; done
