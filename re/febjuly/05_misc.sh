cd ~/ota-work/tree
for v in old new july; do echo "== $v"; for s in remove_oem_app.sh license_file_copytosdcard.sh license_file_copytooem.sh cp_oem_config.sh hotel_server.sh replace_file.sh; do [ -e $v/system/system/bin/$s ] && echo "  has $s"; done; done
echo "== backdoor greps (rc files) july vs old"
for v in old july; do echo "-- $v"; grep -rlE 'hotel_server|systemmix|dbgserver|/system/xbin/su|qw' $v/system/system/etc/init $v/vendor/etc/init 2>/dev/null; ls $v/system/system/xbin $v/vendor/bin | grep -iE '^(su|qw|wifi)$|systemmix'; done
grep -n 'wifi\|qw' july/system/system/etc/init/hw/init.rc | head
