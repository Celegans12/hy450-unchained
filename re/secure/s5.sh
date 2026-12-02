#!/bin/bash
O=<project>/re/secure; cd $O
python3 -I ta_hdr.py ~/ota-work/vendorlibs/lib/optee_armtz/*.ta | tee out_ta_hdr.txt
for t in ~/ota-work/vendorlibs/lib/optee_armtz/*.ta; do echo "== $t"; strings -n 6 $t | grep -i -E "version|keymaster|gatekeeper|attest|sunxi|allwinner|build|20[12][0-9]|\.c$|optee|km_|KM_VERSION|rsa|ecdsa" | sort -u | head -40; done > out_ta_strings.txt
wc -l out_ta_strings.txt
