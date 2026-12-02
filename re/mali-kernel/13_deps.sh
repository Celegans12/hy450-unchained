#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
for m in *.ko; do u=$(arm-linux-gnueabi-nm -u $m | grep -c -E 'kbase|mali'); [ "$u" != 0 ] && echo "$m imports $u kbase/mali syms"; done
arm-linux-gnueabi-nm mali_kbase.ko | grep ' __ksymtab_' 
ls ~/ota-work/julyx/vendor/lib/modules 2>/dev/null | head -40
grep -l -a 'mali0' ~/ota-work/julyx/vendor/bin/* ~/ota-work/julyx/vendor/bin/hw/* ~/ota-work/julyx/vendor/lib/*.so ~/ota-work/julyx/vendor/lib/hw/*.so ~/ota-work/julyx/vendor/lib/egl/*.so 2>/dev/null
