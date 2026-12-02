cd <project>/re/bootloader/work; mkdir -p items
python3 -I ../pkg.py fw/boot_package.fex fw/feb_pkg.bin items | tee ../out_pkg.txt
ls -la items; file items/*
for f in items/*; do echo "== $f"; strings -n 8 $f | grep -iE "version|built|optee|tee|bl31|atf|scp|arisc|U-Boot 20|monitor|secure|v[0-9]\.[0-9]" | head -12; done
xxd -l 64 fw/u-boot.fex; cmp fw/u-boot.fex items/boot_package_u-boot.bin | head -2
