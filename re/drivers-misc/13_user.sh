#!/bin/bash
cd ~/ota-work
O=<project>/re/drivers-misc
T=tree/new/vendor
{
echo "== which tree is July?"; ls -la tree/new tree/old julyx | head -30
diff -rq tree/new/vendor/usr/keylayout julyx/vendor/usr/keylayout 2>&1 | head -5
echo "== binaries referencing sunxi-ir / uinput / multi_ir"
grep -rlaE "sunxi-ir-uinput|sunxi-ir|multi_ir|multiir" julyx/vendor julyx/vbin julyx/sbin julyx/system 2>/dev/null | head -30
echo "== binaries referencing HYSD-VATOUCH"
grep -rlaE "VATOUCH|vatouch|input_emulator" julyx/ tree/new 2>/dev/null | head -20
echo "== keylayout sunxi-ir-uinput"; cat $T/usr/keylayout/sunxi-ir-uinput.kl
echo "== keylayout sunxi-ir"; cat $T/usr/keylayout/sunxi-ir.kl
echo "== sunxi-ir-vendor"; cat $T/usr/keylayout/sunxi-ir-vendor.kl
echo "== customer_ir_ff00"; cat $T/usr/keylayout/customer_ir_ff00.kl
echo "== virtual-remote"; cat $T/usr/keylayout/virtual-remote.kl
echo "== sunxi-keyboard (system)"; cat tree/new/system/system/usr/keylayout/sunxi-keyboard.kl
echo "== line counts"; wc -l $T/usr/keylayout/*.kl
echo "== oem keylayouts"; find . -path '*oem*' \( -name '*.kl' -o -name '*.idc' \) 2>/dev/null | head; find . -iname '*oem*' -maxdepth 3 -type d 2>/dev/null | head
echo "== props"
grep -hiE "standby|suspend|sleep|ir|power|wake|hwrng|multi" julyx/vendor.build.prop julyx/vendor.allprops julyx/system.build.prop julyx/product.build.prop 2>/dev/null | sort -u | head -80
echo "== ueventd modes"
grep -hE "sunxi|input|hwrng|smc|soc_info|sunxi-reg|bootevent|uinput|video|i2c|rtc|watchdog|memremap|lirc" julyx/sys/etc/ueventd.rc tree/new/vendor/ueventd.rc 2>/dev/null
echo "== rc chmod/chown/write of relevant nodes"
grep -rnhE "sunxi_standby|time_to_wakeup|sunxi_info|sys_info|soc_info|sunxi_smc|sunxi-reg|bootevent|hwrng|rng_current|dramfreq|devfreq|cpuidle|scaling_governor|power/state|autosleep|wakeup_count|/proc/sunxi|input|lirc|rc0|protocols|uinput" julyx/vendor/etc/init julyx/system/etc/init 2>/dev/null | head -80
} > $O/13_user.txt 2>&1
