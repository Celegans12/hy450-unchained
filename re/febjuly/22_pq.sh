cd ~/ota-work/tree
O=<project>/re/febjuly/out
D=<project>/re/display/out
{
echo "== TSE hashes"
for f in old/vendor/etc/display/mips/database.TSE new/vendor/etc/display/mips/database.TSE july/vendor/etc/display/mips/database.TSE $D/feb/mips/database.TSE $D/jul/mips/database.TSE; do echo "$(sha256sum $f|cut -c1-12) $(stat -c%s $f) $(strings -n6 $f | grep -m3 -E '20[0-9]{2}[-/.]?[01][0-9][-/.]?[0-3][0-9]|[Vv]er' | tr '\n' '|') $f"; done
echo "== other vendor/etc/display files changed?"; grep 'etc/display\|tvconfig' $O/filediff_vendor.txt
echo "== bootloader-partition mips dir compare feb vs jul"
for f in $(ls $D/feb/mips); do cmp -s $D/feb/mips/$f $D/jul/mips/$f && echo "same $f" || echo "DIFF $f"; done
echo "== vendor mips vs bootloader mips (july)"
for f in $(ls july/vendor/etc/display/mips); do [ -e $D/jul/mips/$f ] && { cmp -s july/vendor/etc/display/mips/$f $D/jul/mips/$f && echo "same $f" || echo "DIFF $f"; }; done
echo "== feb vendor TSE vs feb bootloader TSE"; cmp old/vendor/etc/display/mips/database.TSE $D/feb/mips/database.TSE && echo same
echo "== feb vendor TSE vs JULY bootloader TSE"; cmp old/vendor/etc/display/mips/database.TSE $D/jul/mips/database.TSE && echo same
echo "== july vendor TSE vs FEB bootloader TSE"; cmp july/vendor/etc/display/mips/database.TSE $D/feb/mips/database.TSE && echo same
ls july/vendor/etc/tvconfig
} > $O/pq.txt 2>&1; cat $O/pq.txt
