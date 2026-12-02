#!/bin/bash
grep -rln "persist.display.keystone" ~/ota-work/jadx/new/*/sources 2>/dev/null | head
grep -rl "persist.display.keystone" ~/ota-work/julyx/vendor ~/ota-work/julyx/slib ~/ota-work/julyx/vbin ~/ota-work/julyx/sys 2>/dev/null | head
grep -l "persist.display.keystone" ~/ota-work/re-display/* 2>/dev/null
strings -n 6 ~/ota-work/re-display/libkeystone.so | grep -i "persist\|keystone_" | head
