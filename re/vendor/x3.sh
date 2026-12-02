W=~/ota-work/julyx; cd $W; LP=~/ota-work/apctv/lp
mkdir -p sbin
for f in replace_file.sh update_bootresource.sh hotel_server.sh update_oem.sh change_bootlogo.sh start_app.sh remove_oem_app.sh license_file_copytosdcard.sh license_file_copytooem.sh cp_oem_config.sh qw iosmain bleaudiod systemmixservice gpioservice isomountservice multi_ir usbd gmsopt appsdisable preinstall pppoe-connect treadahead wifi awlogd kmsgd blank_screen; do
 debugfs -R "dump /system/bin/$f sbin/$f" $LP/system_a.img >/dev/null 2>&1
done
mkdir -p vbin; for f in install-recovery.sh dbgserver dom2reg multi_ir_vendor vohci dispconfig parsedispconfig hwcdebug osd-image afbd_wb cpu_monitor ramparser uart-bridge uart-setup loadmips svp-suspend; do debugfs -R "dump /bin/$f vbin/$f" $LP/vendor_a.img >/dev/null 2>&1; done
ls -la sbin vbin
grep -v "^ *$" vbin/install-recovery.sh 2>/dev/null | head
for f in sbin/*.sh sbin/gmsopt sbin/appsdisable sbin/preinstall; do file $f | grep -q text && { echo "=== $f"; cat $f; }; done
