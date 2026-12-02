#!/bin/bash
cd ~/ota-work
ls -la apctv/rd/oem 2>&1 | head
for f in $(find ~/ota-work -path '*keylayout*' -name 'customer_ir_fd02.kl' 2>/dev/null | head -3); do echo "== $f"; cat $f; done
echo "== vendor fd02"; cat tree/new/vendor/usr/keylayout/customer_ir_fd02.kl
echo "== vendor 1608"; cat tree/new/vendor/usr/keylayout/customer_ir_1608.kl
echo "== vendor 3412"; head -40 tree/new/vendor/usr/keylayout/customer_ir_3412.kl
