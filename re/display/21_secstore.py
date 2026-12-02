import sys,re,struct,zlib
E='<project>/backup/emmc-head-2713MiB.img'
f=open(E,'rb')
# scan first 40MiB for 4K blocks with printable names typical of secure storage
f.seek(0); head=f.read(40*1024*1024)
for kw in [b'widevine',b'ec_key',b'rsa_key',b'mips_projectID',b'keybox_list',b'macaddr',b'serial',b'snum',b'key_burned']:
    offs=[m.start() for m in re.finditer(re.escape(kw),head)]
    print(kw, [hex(o) for o in offs[:12]], len(offs))
