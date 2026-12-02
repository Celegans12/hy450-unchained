cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -c 'aaa; s 0x4d9a; pd 12; s 0x4c50; pd 14; s 0x8200; pd 10' lib/libhalcpucomm.so 2>/dev/null
strings -n3 lib/libhalcpucomm.so | grep -i -E "dumpstack|debuggerd|kill|sh$|^cat|ps " 
