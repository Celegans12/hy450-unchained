cd ~/ota-work/julyx
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt sym.imp.bind' vbin/dbgserver 2>/dev/null
for a in $(r2 -q -e scr.color=0 -c 'aaa; axtj sym.imp.bind' vbin/dbgserver 2>/dev/null | python3 -c 'import json,sys;[print(hex(x["from"])) for x in json.load(sys.stdin)]'); do r2 -q -e scr.color=0 -e asm.bytes=false -c "aaa; pd -30 @ $a" vbin/dbgserver 2>/dev/null | grep -E "mov|htons|rev16|0x[0-9a-f]{3,4}" | tail -12; done
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; axt sym.imp.system' vbin/dbgserver 2>/dev/null
