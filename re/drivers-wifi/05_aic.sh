#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
F=~/ota-work/julyx/vendor/etc/firmware
echo "===== bsp strings"; strings -n 5 $M/aic8800_bsp.ko | grep -iE "\.bin|\.txt|version|8800|chip|/vendor|path|firmware|aicbsp|proc|debugfs|rfkill|sdio|u0[1-3]|test" | sort -u | head -120
echo "===== fdrv version/fw/paths"; strings -n 5 $M/aic8800_fdrv.ko | grep -iE "version|\.bin|\.txt|\.ini|/vendor|/data|/proc|/sys|debugfs|regdom|country|alpha|ccode" | sort -u | head -120
echo "===== fdrv private cmds"; strings -n 4 $M/aic8800_fdrv.ko | grep -E "^[A-Z][A-Z0-9_-]{3,}$" | sort -u | head -200
echo "===== fdrv ioctl/priv"; strings -n 5 $M/aic8800_fdrv.ko | grep -iE "ioctl|priv|android|DRIVER|copy_from|iwpriv|vendor|testmode|mp_|rftest|setcmd|android_priv" | sort -u | head -80
echo "===== fdrv syms"; arm-linux-gnueabi-nm $M/aic8800_fdrv.ko | grep -iE "ioctl|priv|debugfs|proc_|android|testmode|vendor|capable|cmd" | head -100
echo "===== fdrv undef capable/debugfs/proc"; arm-linux-gnueabi-nm -u $M/aic8800_fdrv.ko | grep -iE "capable|debugfs|proc_|copy_from|sunxi|addr|rfkill|request_firmware|filp|kernel_read|vfs" 
echo "===== bsp undefs"; arm-linux-gnueabi-nm -u $M/aic8800_bsp.ko | grep -iE "capable|debugfs|proc_|sunxi|addr|rfkill|request_firmware|filp|kernel_read|vfs|sysfs|misc"
echo "===== btlpm strings"; strings -n 4 $M/aic8800_btlpm.ko | grep -iE "proc|sleep|lpm|bt|wake|gpio|version|%s" | sort -u | head -60
arm-linux-gnueabi-nm -u $M/aic8800_btlpm.ko | head -60
echo "===== fw dirs"; ls -la $F/aic8800d80 $F/aic8800dc; ls -la $F | grep -iE "fmac|lmac|fw_|aic|wcn|wkey|regul"
echo "===== fw version strings"; for f in $F/fmacfw_8800d80_u02.bin $F/fmacfw_8800d80_h_u02.bin $F/fw_patch_8800d80_u02.bin $F/fw_adid_8800d80_u02.bin $F/fmacfw_patch_8800dc_u02.bin $F/fmacfw_patch_8800dc_h_u02.bin $F/fw_patch_u03.bin $F/fmacfw.bin $F/fmacfw_patch.bin $F/aic8800d80/* $F/aic8800dc/*; do [ -f "$f" ] || continue; echo "-- $f $(stat -c %s $f) $(md5sum < $f | cut -c1-12)"; strings -n 6 $f | grep -iE "20[12][0-9]|ver|v[0-9]+\.[0-9]|git|tag|build" | head -5; done
