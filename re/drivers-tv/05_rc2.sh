#!/bin/bash
J=~/ota-work/julyx/vendor
cd $J
echo "== init.tv_input.rc"; cat etc/init/hw/init.tv_input.rc
echo "== init.sun50iw12p1.rc 30-130"; sed -n 1,140p etc/init/hw/init.sun50iw12p1.rc
echo "== tvserver.rc"; cat etc/init/tvserver.rc
echo "== init.display.rc"; cat etc/init/init.display.rc
echo "== ueventd files"; find . -name 'ueventd*'
for u in $(find . -name 'ueventd*'); do echo "-- $u"; cat $u; done
echo "== modules.load anywhere"; find ~/ota-work -maxdepth 6 -name 'modules.load*' 2>/dev/null
