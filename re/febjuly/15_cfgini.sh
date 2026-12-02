cd ~/ota-work/tree
f=july/product/etc/config.ini; ls -l $f old/product/etc/config.ini; file $f old/product/etc/config.ini
iconv -f gbk -t utf-8 $f | tr -d '\r' | grep -v '^\s*##' | grep -v '^\s*$' | tr '\n' ' ' | head -c 4000; echo
echo; ls -l old/product/etc july/product/etc; sha256sum old/product/etc/config.ini new/product/etc/config.ini july/product/etc/config.ini
