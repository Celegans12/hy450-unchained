#!/bin/bash
cd <project>/re/secure
python3 -I find_tapub2.py ../bootloader/work/items/boot_package_optee.bin ~/ota-work/vendorlibs/lib/optee_armtz/2233b43b-cec6-449a-9509469f5023e425.ta | tee out_tapub2.txt
