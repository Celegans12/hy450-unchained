#!/bin/bash
W=~/ota-work/re-display; cd $W
which jadx baksmali apktool dexdump 2>/dev/null; ls ~/tools ~/ota-work 2>/dev/null | head -40
L=~/ota-work/apctv/lp
debugfs -R "ls -l /app/MagcubicOS" $L/product_a.img 2>/dev/null
debugfs -R "dump /app/MagcubicOS/MagcubicOS.apk $W/MagcubicOS.apk" $L/product_a.img 2>/dev/null
ls -la MagcubicOS.apk
