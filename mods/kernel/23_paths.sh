T=~/ota-work/tree/july
ls $T
find $T \( -name 'hotel_server.sh' -o -name 'replace_file.sh' -o -name '*whitelist*.ini' -o -name 'grant_permission_apps.ini' -o -name 'allow_skip_permissions_review.ini' -o -name 'customer_ir_*.kl' -o -iname '*hyk*' -o -iname '*katniss*' -o -iname '*toofifi*' -o -iname 'systemmix*' -o -name 'dbgserver*' -o -iname '*softwinner*update*' -o -iname 'Update*.apk' \) 2>/dev/null | sed "s|$T||"
grep -rh "hotel_server\|replace_file\|systemmix\|dbgserver" $T/*/etc/init $T/system/etc/init 2>/dev/null | head -30
