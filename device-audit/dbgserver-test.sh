#!/system/bin/sh
tail -1 /vendor/bin/dbgserver
setprop ctl.start dbgserver; sleep 3
echo "init.svc.dbgserver=$(getprop init.svc.dbgserver) pid=[$(pidof dbgserver)]"
netstat -tln 2>/dev/null | grep -c ":65528" | sed 's/^/listeners on 65528: /'
logcat -d -s HY450Hardening:* | grep applied | tail -1 | cut -c1-200
