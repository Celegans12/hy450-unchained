#!/bin/bash
L=~/ota-work/re-display/libsurfaceflinger.so
cd /tmp
timeout 500 r2 -q -e bin.relocs.apply=true -e anal.timeout=400 -c 'aa; aar; s `/ persist.display.keystone_ltx~[0]`; ?v $$; axt @ str.persist.display.keystone_ltx; axt @ str.SF_read__persist.sys.keystone_vafaa; afl~Keystone; afl~keystone' $L 2>&1 | tail -40
