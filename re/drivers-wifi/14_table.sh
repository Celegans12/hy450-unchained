#!/bin/bash

python3 -I <project>/re/drivers-wifi/14_table.py ~/ota-work/wifibins/_bin_hw_wireless_hwinfo | fold -w 3000
echo "== libbt-aic"; strings -n 5 ~/ota-work/wifibins/_lib_libbt-aic.so | grep -iE "/dev|/proc|/sys|lpm|\.bin|ver|baud|bdaddr|conf|aicbt|sleep|patch" | sort -u | head -60
