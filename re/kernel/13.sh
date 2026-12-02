P=<project>/backup/partitions
strings -n 4 $P/env_a.img | head -90
echo ==== vendor_boot cmdline
python3 -c "
b=open('$P/vendor_boot_a.img','rb').read(); print(b[:8]); print(b[28:28+2048].split(b'\0')[0])"
