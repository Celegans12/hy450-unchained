#!/bin/bash
grep -n -B8 'aic8800_bsp.ko' ~/ota-work/tree/july/vendor/etc/init/*.rc ~/ota-work/tree/july/vendor/etc/init/hw/*.rc 2>/dev/null | grep -E '^\S+-[0-9]+-on |aic8800_bsp|^\S+:[0-9]+:on ' | head
grep -rn -B30 'aic8800_bsp.ko' ~/ota-work/tree/july/vendor/etc/init/ 2>/dev/null | grep -E ' on ' | tail -2
