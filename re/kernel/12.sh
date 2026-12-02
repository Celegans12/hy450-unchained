O=~/ota-work/kre; cd $O/etc
cat ueventd.rc; echo ==== ; cat init/init.input.rc; echo ====; cat init/init.hotack.rc; echo ===; cat init/init.display.rc | head -60
echo "== cmdline in boot hdr"; python3 -c "
b=open('~/ota-work/apctv/boot_july_stock.img','rb').read(); print(b[44:44+1536].rstrip(b'\0'))"
echo "== env selinux"; for f in ~/ota-work/apctv/bootloader_july.img ~/ota-work/apctv/ue_july; do strings -n 6 $f | grep -iE "selinux|bootargs|loglevel|init_debug|initcall|androidboot\.|console=" | head -20; done
ls ~/ota-work/ | head -50
