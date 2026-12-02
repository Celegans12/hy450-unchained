VM=~/ota-work/apctv/vmx/vmlinux; OD=arm-linux-gnueabi-objdump
S=$(arm-linux-gnueabi-nm -n $VM | awk '$3=="fan_io_status_read"{print $1}'); E=$(arm-linux-gnueabi-nm -n $VM | awk -v s=$S 'f{print $1; exit} $1==s{f=1}')
$OD -d --no-show-raw-insn --start-address=0x$S --stop-address=0x$E $VM | tail -n +7
python3 - $VM <<'PY'
import sys
d=open(sys.argv[1],'rb').read()
for va in (0xc1163428,0xc1163407):
    off=0xa21000+va-0xc0b11000; print(hex(va), d[off:off+80].split(b'\0')[0])
PY
arm-linux-gnueabi-objdump -d --no-show-raw-insn --start-address=0xc05d7000 --stop-address=0xc05da000 $VM | awk '/^c0[0-9a-f]+ </{fn=$2} /#(500|504)]/{print fn}' | sort | uniq -c
