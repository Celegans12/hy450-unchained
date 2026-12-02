cd ~/ota-work/tree
O=<project>/re/febjuly/out
c(){ tr -d '\r' | sed 's/[ \t]*$//;s/^[ \t]*//' | grep -v '^##' | grep -v '^$'; }
diff <(iconv -f gbk -t utf-8 old/product/etc/config.ini | c) <(c < july/product/etc/config.ini) > $O/config_ini.diff; cat $O/config_ini.diff
