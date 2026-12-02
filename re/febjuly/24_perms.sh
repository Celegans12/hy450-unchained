cd ~/ota-work/tree
O=<project>/re/febjuly/out
perm(){ aapt dump permissions "$1" 2>/dev/null | grep -oE "uses-permission: name='[^']+'|^permission: [^ ]+" | sed "s/uses-permission: name=//;s/'//g" | sort -u; }
{
pair(){ echo "######## $1 vs $2"; diff <(perm old/$1) <(perm july/$2) | grep '^[<>]'; aapt dump badging old/$1 2>/dev/null | grep -oE "sharedUserId='[^']*'" ; aapt dump badging july/$2 2>/dev/null| grep -oE "sharedUserId='[^']*'"; }
pair product/app/SpectraOS/SpectraOS.apk product/app/MagcubicOS/MagcubicOS.apk
for f in $(grep -h '\.apk$' $O/filediff_product.txt $O/filediff_system.txt | grep -v 'SpectraOS\|MagcubicOS\|ExactCalc\|AtvRemote'); do
 p=system; grep -qF "$f" $O/filediff_product.txt && p=product
 pair $p/$f $p/$f
done
} > $O/apk_perms.diff
cat $O/apk_perms.diff
for v in old july; do aapt dump xmltree $v/product/app/$( [ $v = old ] && echo SpectraOS/SpectraOS.apk || echo MagcubicOS/MagcubicOS.apk) AndroidManifest.xml | grep -m1 -i sharedUserId; done
