cd ~/ota-work/vendorlibs
O=<project>/re/vendor
nm -D -C --defined-only bin/hw/tvserver | awk '{$1="";$2="";print}' | sed 's/(.*//' | sort -u > $O/tvserver_syms.txt
wc -l $O/tvserver_syms.txt
grep -o -E "^ *(C[A-Za-z]+|AwEnv|TvServer[A-Za-z]*)::[A-Za-z0-9_]+" $O/tvserver_syms.txt | sed 's/^ *//' | awk -F:: '{a[$1]=a[$1]" "$2} END{for(k in a) print k":"a[k]}' 
