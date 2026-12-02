#!/bin/bash
cd ~/ota-work/apctv/lp
debugfs -R "ls -p /system" system_a.img 2>/dev/null
debugfs -R "ls -p /system/system_ext" system_a.img 2>/dev/null
debugfs -R "ls -p /system/system_ext/priv-app" system_a.img 2>/dev/null
debugfs -R "ls -p /system/system_ext/app" system_a.img 2>/dev/null
debugfs -R "ls -p /" product_a.img 2>/dev/null
debugfs -R "ls -p /overlay" product_a.img 2>/dev/null
debugfs -R "ls -p /" vendor_a.img 2>/dev/null
debugfs -R "ls -p /app" vendor_a.img 2>/dev/null
debugfs -R "ls -p /overlay" vendor_a.img 2>/dev/null
