#!/bin/bash
# Make a patch file from an edit script applied to a pristine copy of a kbase source tree.
# usage: 97_mkpatch.sh NNNN-name.patch "description" <edit-script.sh> [tree]   tree = r47p0 (default) | g29p1
# (edit script runs inside the copy root, which holds drivers/ and include/)
set -e
N=$1; DESC=$2; ED=$3; TREE=${4:-r47p0}
case $TREE in
  r47p0) S=~/build/h713/kbase-r47p0/src/kernel; P=<project>/mods/kernel/mali/patches-r47p0-mainline ;;
  g29p1) S=~/build/h713/kbase-g29p1/rk; P=<project>/mods/kernel/mali/patches-g29p1-mainline ;;
  *) echo "unknown tree $TREE"; exit 1 ;;
esac
T=$(mktemp -d); mkdir -p $P
mkdir -p $T/a $T/b; cp -a $S/drivers $S/include $T/a/
for p in $P/*.patch; do [ -f "$p" ] && [ "$(basename $p)" != "$N" ] && (cd $T/a && patch -p1 -s < $p); done
cp -a $T/a/. $T/b/
(cd $T/b && bash $ED)
{ echo "$DESC"; echo; (cd $T && diff -ruN a b || true); } > $P/$N
echo "wrote $P/$N ($(grep -c '^[-+][^-+]' $P/$N) changed lines)"; rm -rf $T
