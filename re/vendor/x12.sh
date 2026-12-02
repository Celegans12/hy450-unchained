W=~/ota-work/julyx; cd $W; LP=~/ota-work/apctv/lp
mkdir -p fw; [ -d fw/framework ] || debugfs -R "rdump /system/framework fw" $LP/system_a.img >/dev/null 2>&1
ls fw/framework | grep -v -E "^(arm|oat)$" | tr '\n' ' '; echo
for j in fw/framework/*.jar; do n=$(unzip -p $j 'classes*.dex' 2>/dev/null | grep -a -c -E "vendor/aw/homlet/tvsystem|vendor/display/config"); [ "$n" != "0" ] && echo "$j $n"; done
strings -n4 ~/ota-work/vendorlibs/lib/vendor.aw.homlet.tvsystem.tvserver@1.0.so | grep -E "^[A-Z][A-Z0-9_]{3,}$" | head -150 | tr '\n' ' '
