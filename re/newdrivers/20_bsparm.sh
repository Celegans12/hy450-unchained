#!/bin/bash
modinfo -F parm ~/ota-work/vendorlibs/lib/modules/aic8800_bsp.ko
strings -n 5 ~/ota-work/vendorlibs/lib/modules/aic8800_bsp.ko | grep -E '^/vendor|^/lib|/etc/firmware|request_firmware|filp_open|kernel_read' | sort -u
grep -h -E 'aic8800|firmware' ~/ota-work/tree/july/vendor/etc/init/*.rc 2>/dev/null | head -8
grep -E 'ro.board.platform|ro.hardware.egl|ro.product.board|ro.build.version.release=' ~/fwdl/hy450max_mf/work/tree/vendor_a/build.prop | head
