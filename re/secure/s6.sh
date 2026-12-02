#!/bin/bash
O=<project>/re/secure; cd $O
I=<project>/re/bootloader/work/items
for t in ~/ota-work/vendorlibs/lib/optee_armtz/*.ta; do python3 -I find_tapub.py $I/boot_package_optee.bin $t ta_pubkey_modulus.bin; done | tee out_tapub.txt
