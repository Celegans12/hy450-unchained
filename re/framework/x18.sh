#!/bin/bash
# Vendor properties read/written by framework+services (non-AOSP-looking)
D=~/ota-work/julyx/fwjadx
R=<project>/re/framework
cd $D
grep -rhoE 'SystemProperties\.(get|getInt|getBoolean|getLong|set)\("[^"]+"(, *"?[^,)"]*"?)?' services/sources framework/sources awbms/sources \
 | sed -E 's/SystemProperties\.//' | grep -E '"(persist\.sys|persist\.hisi|persist\.display|persist\.screenoff|persist\.timeout|persist\.bluetooth\.a2dp|htc|hotack|sys\.(fake|need|swipe|faketouch|htc|prj)|persist\.vendor|ro\.(htc|hotack|product\.customer|sys\.(prj|htc))|persist\.prj|hisi)' \
 | sort | uniq -c | sort -k2 > $R/x18_props.txt
wc -l < $R/x18_props.txt
awk '{$1="";print}' $R/x18_props.txt | sed -E 's/^ (get|getInt|getBoolean|getLong|set)\("([^"]+)".*/\2 \1/' | sort -u | awk '{a[$1]=a[$1]" "$2} END{for(k in a)print k":"a[k]}' | sort
echo "### files per prop (top)"
for p in $(awk '{$1="";print}' $R/x18_props.txt | grep -oE '"[^"]+"' | head -0); do :; done
grep -rlE 'persist\.sys\.(hotelserver_run|replace_start|cp_oem_config|license_file|install_start|bootevent|tpryauto|panelvalue|keystoneAngle|prj\.)' services/sources framework/sources | sed 's#.*/sources/##'
