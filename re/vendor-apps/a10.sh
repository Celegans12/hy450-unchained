#!/bin/bash
cd ~/ota-work/apctv/lp
debugfs -R "ls -p /etc" product_a.img 2>/dev/null | awk -F/ '{print $6}' | tr '\n' ' '; echo
debugfs -R "cat /etc/config.ini" product_a.img 2>/dev/null
