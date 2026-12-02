#!/bin/bash
# Why was soong_build killed? Kernel OOM messages, swap setup, current memory.
dmesg 2>/dev/null | grep -iE 'out of memory|oom-kill|Killed process' | tail -5 || echo "(dmesg not readable)"
free -g; swapon --show
cat /proc/sys/vm/overcommit_memory /proc/sys/vm/swappiness
grep -iE 'soong_build|siso' ~/aosp17/out/soong/siso.INFO 2>/dev/null | grep -iE 'mem|rss' | tail -3
