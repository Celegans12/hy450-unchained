cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -e bin.relocs.apply=true -c 'aaa; axt sym.imp.system' lib/libhalcpucomm.so 2>/dev/null
for a in $(r2 -q -e scr.color=0 -e bin.relocs.apply=true -c 'aaa; axtj sym.imp.system' lib/libhalcpucomm.so 2>/dev/null | python3 -c 'import json,sys; [print(hex(x["from"])) for x in json.load(sys.stdin)]'); do
 r2 -q -e scr.color=0 -e bin.relocs.apply=true -c "aaa; s $a; pd -12" lib/libhalcpucomm.so 2>/dev/null | grep -E "str\.|ldr|add|bl" | tail -8
done
