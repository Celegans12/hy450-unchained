#!/bin/bash
M=~/ota-work/vendorlibs/lib/modules
F=$M/aic8800_fdrv.ko
echo "== cmd-like strings"; strings -n 3 $F | grep -E "^[A-Za-z][A-Za-z0-9_-]{2,30}$" | grep -E "^[A-Z0-9_-]+$|^(set|get|rd|wr|rf|test)" | sort -u | tr '\n' ' '
echo; echo "== priv_cmd refs"; arm-linux-gnueabi-objdump -dr $F --no-show-raw-insn | awk '/<android_priv_cmd>:/,/^$/' | grep -E "bl\s|R_ARM_CALL" | grep -oE "<[a-z_0-9]+>|R_ARM_CALL\s+\S+" | sort | uniq -c | sort -rn | head -40
echo "== handle_private_cmd calls"; arm-linux-gnueabi-objdump -dr $F --no-show-raw-insn | awk '/<handle_private_cmd>:/,/^$/' | grep -E "R_ARM_CALL" | awk '{print $3}' | sort | uniq -c | sort -rn | head -40
echo "== do_ioctl"; arm-linux-gnueabi-objdump -dr $F --no-show-raw-insn | awk '/<rwnx_do_ioctl>:/,/^$/' | grep -E "cmp|R_ARM_CALL|movw|mov\s+r[0-9], #" | head -60
echo "== debugfs file names"; strings -n 3 $F | grep -E "^(stats|txq|acsinfo|fw_dbg|rc|regdbg|mib|run_fw|chaninfo|oppps|noa|last_rx|diags|mem|dbg|stack|ps|config|wifi|tx|rx|fw_trace|trace|twt|hwq|sys|bt)[a-z_]*$" | sort -u | tr '\n' ' '
echo; echo "== debugfs fops users"; arm-linux-gnueabi-objdump -dr $F --no-show-raw-insn | grep -B3 "debugfs_create_file" | grep -E "mov\s+r1, #" | sort | uniq -c
echo "== capable usage"; arm-linux-gnueabi-nm -u $F | grep -iE "capable|ns_capable"; arm-linux-gnueabi-nm -u $M/aic8800_bsp.ko $M/aic8800_btlpm.ko $M/sunxi_rfkill.ko | grep -iE "capable"
echo "== sunxi_addr class attr modes"; arm-linux-gnueabi-objdump -s -j .data ~/ota-work/fanmod/vb/x/lib/modules/sunxi_addr.ko | sed -n '/0140/,/01a0/p'
echo "== rfkill sysfs attrs"; strings -n 3 $M/sunxi_rfkill.ko | grep -E "power_state|scan_device|bus_index|wlan|bt|%" | sort -u | head -40
arm-linux-gnueabi-objdump -dr --no-show-raw-insn $M/sunxi_rfkill.ko | awk '/scan_device_store>:|power_state_store>:/,/^$/' | grep -E "R_ARM_CALL|cmp" | head -30
