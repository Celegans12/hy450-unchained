#!/bin/bash
# Survey the mainline project for rootfs builders, FEL boot scripts and probe/test tooling (read only).
cd ~/build/h713
git log -1 --format='%h %cd %s' --date=short
ls; echo "== mainline/"; ls mainline; echo "== mainline/build"; ls mainline/build
echo "== docs"; ls docs 2>/dev/null | head -60
echo "== rootfs / debian / fel mentions (files)"
grep -rlsiE 'debootstrap|mmdebstrap|rootfs' --include=*.sh --include=*.md --include=Makefile . 2>/dev/null | grep -v '/linux-\|/u-boot/\|/arm-trusted' | head -30
echo "== fel scripts"
find . -path ./mainline/build/out -prune -o -type f \( -iname '*fel*' -o -iname '*probe*' -o -iname '*smoke*' \) -print 2>/dev/null | grep -v '/linux-\|/u-boot/\|/arm-trusted\|/sunxi-tools/' | head -30
