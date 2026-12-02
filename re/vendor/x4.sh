W=~/ota-work/julyx; cd $W; LP=~/ota-work/apctv/lp
for f in update_bootresource.sh update_oem.sh change_bootlogo.sh remove_oem_app.sh license_file_copytosdcard.sh license_file_copytooem.sh cp_oem_config.sh iosmain bleaudiod preinstall_app; do
 for img in system product vendor; do
  for d in /system/bin /bin /system/xbin; do
   debugfs -R "stat $d/$f" $LP/${img}_a.img 2>/dev/null | grep -q Inode && echo "FOUND $img $d/$f"
  done
 done
done
grep -E "preinstall_app|customer.prop|/oem" -r sys/etc/init vendor/etc/init product/etc 2>/dev/null | head
debugfs -R "ls -l /system/bin" $LP/system_a.img 2>/dev/null | awk '{print $NF}' > sysbin.names
wc -l sysbin.names
# compare with old/new trees
ls ~/ota-work/tree/new/ | head; 
