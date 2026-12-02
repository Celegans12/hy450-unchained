#!/bin/bash
L=~/ota-work/apctv/lp; W=~/ota-work/re-display; O=$W/ta; mkdir -p $O
for u in 2233b43b-cec6-449a-9509469f5023e425 663d017b-102d-4fe0-c086523e1c754846; do
 debugfs -R "dump /lib/optee_armtz/$u.ta $O/$u.ta" $L/vendor_a.img 2>/dev/null
 echo "=== $u"; xxd $O/$u.ta | head -3
 strings -n 6 $O/$u.ta | grep -iE 'keymaster|gatekeeper|widevine|oemcrypto|keybox|playready|attest|hdcp|provision|ta_name|rpmb|secure_storage|sunxi|version' | sort -u | head -25
done
BP=$W/bp/boot_package.fex
python3 -I - $BP <<'PY'
import sys,struct
d=open(sys.argv[1],'rb').read()
n=struct.unpack_from('<I',d,0x20)[0]
for i in range(n):
    e=0x40+i*0x170
    name=d[e+4:e+0x44].split(b'\0')[0]
    off,ln=struct.unpack_from('<II',d,e+0x44)
    print(name,hex(off),ln)
PY
strings -n 6 $BP | grep -iE 'OP-TEE|optee_os|[0-9]\.[0-9]+\.[0-9].*(rc|-)|TEE-|Build|built' | sort -u | head -20
strings -n 6 $BP | grep -iE 'rpmb|secure storage|ssk|huk|keybox|widevine|efuse|chipid' | sort -u | head -30
