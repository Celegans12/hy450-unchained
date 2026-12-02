cd ~/ota-work/tree
O=<project>/re/febjuly/out
{
for p in system vendor product; do
 for f in $(grep -hE '\.so$|/bin/' $O/filediff_$p.txt); do
  for v in old july; do
   [ -e $v/$p/$f ] || { echo "$v $p$f absent"; continue; }
   s=$(strings -n 6 $v/$p/$f | grep -oE 'OpenSSL [0-9][0-9a-z.]+[^"]{0,20}|libcurl/[0-9.]+|curl [0-9]+\.[0-9]+\.[0-9]+|libwebp[^ ]{0,10} ?[0-9.]+|FFmpeg version [^ ]+|Lavf[0-9.]+|ijkplayer[- ]?[0-9][0-9.k-]+|BoringSSL|mbed TLS [0-9.]+|libpng version [0-9.]+|zlib [0-9.]+|SQLite [0-9.]+|[Vv]ersion[:=_ ]+[0-9][0-9._a-zA-Z-]{2,30}' | sort -u | head -6 | tr '\n' ';')
   echo "$v $p$f sz=$(stat -c%s $v/$p/$f) $s"
  done
 done
done
echo "== system crypto libs unchanged?"
for f in system/system/lib/libcrypto.so system/system/lib/libssl.so system/system/lib/libwebp.so system/system/lib64/libcrypto.so system/system/lib/libcurl.so vendor/lib/libcurl.so; do [ -e old/$f ] && echo "$f $(sha256sum old/$f|cut -c1-12) $(sha256sum july/$f|cut -c1-12)"; done
} > $O/libs.txt 2>&1
cat $O/libs.txt
