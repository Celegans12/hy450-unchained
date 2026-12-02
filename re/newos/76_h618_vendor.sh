#!/bin/bash
# super.fex -> raw -> vendor (+system for build.prop) -> pull GPU/gralloc files and props. Read only.
set -e
D=~/fwdl/h618-t95; cd $D; mkdir -p work
[ -s work/super.raw ] || simg2img ex/super.fex work/super.raw
P=<project>/re/newos/lp_extract.py
python3 -I $P work/super.raw
V=$(python3 -I $P work/super.raw | awk '{print $1}' | grep -E '^vendor(_a)?$' | head -1)
python3 -I $P work/super.raw work $V >/dev/null; file work/$V.img | cut -c1-100
mkdir -p tree
if file work/$V.img | grep -qi erofs; then fsck.erofs --extract=tree/vendor work/$V.img >/dev/null 2>&1 || true
else rm -rf tree/vendor; mkdir -p tree/vendor; debugfs -R "rdump / tree/vendor" work/$V.img >/dev/null 2>&1 || true; fi
[ -d tree/vendor/lib ] || { mv tree/vendor tree/v0; mkdir tree/vendor; mv tree/v0/* tree/vendor/ 2>/dev/null || true; }
ls tree/vendor | head -30
echo "== egl / gralloc / hwc / vulkan"
find tree/vendor -iname '*mali*' -o -iname '*gralloc*' -o -iname 'vulkan*' -o -iname '*hwcomposer*' -o -path '*egl*' -type f | sort
echo "== props"; grep -hE 'abilist|cpu.abi|opengles|vulkan|egl|gralloc|hwcomposer|ro.board.platform|ro.build.version.(release|sdk)|first_api' tree/vendor/build.prop tree/vendor/default.prop 2>/dev/null | sort -u
ls tree/vendor/lib/modules 2>/dev/null | grep -iE 'mali|gpu' ; ls tree/vendor/etc/permissions | grep -iE 'vulkan|opengl'
