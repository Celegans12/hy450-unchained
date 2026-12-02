cd ~/ota-work/tree
for v in old july; do for f in product/app/AirPlayServer/lib/arm/libmlicense.so product/app/AirPlayServer/lib/arm/libexplay.so product/app/iOSUsbCastServer/lib/arm/libusbplayer.so product/app/HanYingH713TVApp_HY/lib/arm/libmlicense.so product/app/iOSUsbCastServer/lib/arm/libmplayer.so; do
 [ -e $v/$f ] && echo "$v $f: $(strings -n5 $v/$f | grep -ioE 'openssl[ /][0-9][^ ]*|libcurl[/ ][0-9.]+|curl/[0-9.]+|curl [0-9.]+|mbed ?tls[ /]?[0-9.]*|wolfssl[ /]?[0-9.]*|boringssl|libwebp|SSLv3|TLSv1\.3' | sort | uniq -c | sort -rn | head -5 | tr -s ' ' | tr '\n' ';')"
done; done
echo "== webp anywhere changed?"; grep -il webp <project>/re/febjuly/out/filediff_*.txt
