set -x
W=~/ota-work; O=$W/kre; mkdir -p $O/vmods $O/etc
cd $O
for f in $(debugfs -R "ls /lib/modules" $W/apctv/lp/vendor_a.img 2>/dev/null | tr -s ' ' '\n' | grep -E '\.(ko|load|dep|alias|softdep)$'); do debugfs -R "dump /lib/modules/$f vmods/$f" $W/apctv/lp/vendor_a.img 2>/dev/null; done
debugfs -R "dump /ueventd.rc etc/ueventd.rc" $W/apctv/lp/vendor_a.img
debugfs -R "ls /etc/init" $W/apctv/lp/vendor_a.img 2>/dev/null | tr -s ' ' '\n' | grep '\.rc$' > etc/initlist
mkdir -p etc/init; for f in $(cat etc/initlist); do debugfs -R "dump /etc/init/$f etc/init/$f" $W/apctv/lp/vendor_a.img 2>/dev/null; done
debugfs -R "ls /etc" $W/apctv/lp/vendor_a.img 2>/dev/null | tr -s ' ' '\n' | grep -E '\.rc$|\.sh$' 
for f in $(debugfs -R "ls /etc" $W/apctv/lp/vendor_a.img 2>/dev/null | tr -s ' ' '\n' | grep -E '\.rc$|\.sh$'); do debugfs -R "dump /etc/$f etc/$f" $W/apctv/lp/vendor_a.img 2>/dev/null; done
ls vmods | wc -l; ls etc etc/init
# config from July boot
python3 <project>/device-audit/kernel_extract.py -h 2>&1 | head -20
ls $W/apctv/kernel $W/apctv/rd | head -50
