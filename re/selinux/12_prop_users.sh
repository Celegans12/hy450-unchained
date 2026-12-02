#!/bin/bash
# Who sets/reads the properties seen in the denials (strings search in the July tree).
T=~/ota-work/tree/july
for p in sys.sensors wfdsink.enable.hdcp hotack.vaf.runend hotack.update.running finish_burn_hdcpkey updatecustompq btsco.pcm_support a2dp.sink; do
  echo "== $p"
  grep -rlas --exclude-dir=selinux "$p" $T/vendor $T/system/system/bin $T/system/system/lib $T/system/system/framework $T/system/system/etc $T/system/system/app $T/system/system/priv-app $T/product $T/system/system/system_ext 2>/dev/null | head -8
done
