#!/bin/sh
# Runs ON the projector inside the RAM test (POST it to http://10.45.0.1/cgi-bin/run, it backgrounds itself):
# load every module of this kernel that is not loaded yet, one at a time, the way Android's ueventd coldboot
# would pull them in, and announce each one in the kernel log first. With console=ttyGS0 the PC records the
# kernel console live, so if one of them resets or powers off the SoC, the last "EXP: loading X" names it.
# Skipped as in the Android staging (160): hdmirx (waits for the HDCP key), h713-ce-test; bifrost_kbase
# (the Panfrost product blocklists it).
(
LM=/lib/modules/$(uname -r)
echo "EXP: start, $(find $LM -name '*.ko' | wc -l) modules in the tree" > /dev/kmsg
for f in $(find $LM -name '*.ko' | sort); do
	m=$(basename $f .ko)
	case $m in sun50i-h713-hdmirx|h713-ce-test|bifrost_kbase) continue;; esac
	n=$(echo $m | tr - _)
	grep -q "^$n " /proc/modules && continue
	echo "EXP: loading $m" > /dev/kmsg
	sync
	sleep 1
	out=$(modprobe $m 2>&1 | head -2)
	echo "EXP: done $m [$out]" > /dev/kmsg
	sleep 4
done
echo "EXP: finished, all modules loaded, still alive" > /dev/kmsg
) > /dev/null 2>&1 &
echo "started"
