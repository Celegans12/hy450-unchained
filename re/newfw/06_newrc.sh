#!/bin/bash
J=~/fwdl/hy350max_20260113/work/tree
echo "==== jan init.rc 1385-1425"; sed -n '1385,1425p' $J/system_a/system/etc/init/hw/init.rc
for f in ytb monkey_service runin systemmonitor sysinfod preloaddata fifo_server fix_traceing dragonservice init.console; do echo "==== system/etc/init/$f.rc"; cat $J/system_a/system/etc/init/$f.rc; echo; done
for f in wletd init.ir init.secondmodules init.bluetooth.preload; do echo "==== vendor/etc/init/$f.rc"; cat $J/vendor_a/etc/init/$f.rc; echo; done
echo "==== hosts"; cat $J/system_a/system/etc/hosts
echo "==== oem dir / customer.prop refs"; ls -la $J/system_a/oem $J/system_a/system/etc/*.ini 2>/dev/null; ls $J/system_a/system/etc | head -100
