#!/bin/bash
T=~/ota-work/tree/july
grep -rn -E "by-name/env|env_a|symlink.*env" $T/vendor/etc/init/*.rc $T/vendor/ueventd.rc $T/system/system/etc/init/*.rc 2>/dev/null | head
L=$T/vendor/lib/libtvpq.so
strings -n 4 $L | grep -n -E "^/dev/block|slot_suffix|_a$|_b$|env_|ro.boot.slot" | head
strings -n 4 $T/vendor/bin/hw/tvserver | grep -E "^/dev/block|slot_suffix|ro.boot.slot|env" | head
