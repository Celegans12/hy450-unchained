X=<project>/vendor-fw/hy450-androidpctv/extracted
python3 - $X/vendor_boot.fex <<'PY'
import sys,struct
d=open(sys.argv[1],'rb').read()
print(d[:8], 'size', len(d))
ver,page,kaddr,raddr,vrsize=struct.unpack('<5I',d[8:28])
cmd=d[28:28+2048].split(b'\0')[0]
print('header v',ver,'page',page,'vendor ramdisk',vrsize)
print('cmdline:',cmd.decode())
PY
find / -maxdepth 4 -name 'mkbootimg*' -o -maxdepth 4 -name 'unpack_bootimg*' 2>/dev/null | grep -v proc | head
ls ~/ota-tools
