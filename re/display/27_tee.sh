#!/bin/bash
L=~/ota-work/apctv/lp; W=~/ota-work/re-display; O=$W/bp; mkdir -p $O
for d in /lib/optee_armtz /lib/teetz /lib/tee /etc/tee /lib64/optee_armtz; do debugfs -R "ls -l $d" $L/vendor_a.img 2>/dev/null | sed "s#^#$d: #" | head -20; done
debugfs -R "ls -l /bin/hw" $L/vendor_a.img 2>/dev/null | grep -iE 'tee|keymaster|gatekeeper|drm|widevine|wv' 
debugfs -R "ls -l /lib" $L/vendor_a.img 2>/dev/null | grep -iE 'tee|oemcrypto|wv|widevine|keymaster|kmgk|teec' 
debugfs -R "ls -l /lib/hw" $L/vendor_a.img 2>/dev/null | grep -iE 'keystore|keymaster|gatekeeper'
cd $O; [ -f boot_package.fex ] || python3 -I <project>/device-audit/awimg_list.py "<project>/vendor-fw/hy450-androidpctv/Magcubic HY450 Allwinner H726.img" $O boot_package.fex >/dev/null 2>&1
ls -la $O
f=$(find $O -iname 'boot_package*' | head -1); echo BP=$f
xxd $f | head -20
strings -n 6 $f | grep -iE 'optee|OP-TEE|ta_|uuid|version|monitor|scp|u-boot|keymaster|widevine|soc_cfg|dtb' | sort -u | head -40
