#!/bin/bash
find ~/ota-work -maxdepth 6 -name modules.load 2>/dev/null | while read f; do echo "== $f"; grep -iE "aic|8188|8723|88x2|atbm|sprd|uwe|xr819|btlpm|rtk|rfkill|wireless|addr" $f | tr '\n' ' '; echo; done
find ~/ota-work -maxdepth 7 -name "sunxi_addr.ko" 2>/dev/null
grep -rlsE "modprobe|modules.load" ~/ota-work/julyx/vendor/etc/init 2>/dev/null
