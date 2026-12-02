O=<project>/re/vendor
grep -E "^_ZN" $O/tvserver.strings | c++filt | sed 's/(.*//' | sort -u > $O/tvserver_classes.txt
wc -l $O/tvserver_classes.txt
awk -F:: '{k=$1; $1=""; a[k]=a[k]" "$0} END{for(k in a) print k":"a[k]}' OFS=:: $O/tvserver_classes.txt | grep -v "^std" | cut -c1-900
