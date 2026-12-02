cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; pdf @ 0x0004d0c4' lib/libtvpq.so 2>/dev/null | grep -E "bl|str\.|; \"" | head -30
echo ====setBootLogo; r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; pdf @ 0x0004db58' lib/libtvpq.so 2>/dev/null | grep -E "bl|str\.|; \"" | head -30
echo ====writeEnv; r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; pdf @ 0x0004d4e8' lib/libtvpq.so 2>/dev/null | grep -E "bl|str\.|; \"" | head -30
echo ====xrefs copyFile; r2 -q -e scr.color=0 -c 'aaa; axt 0x0004d0c4' lib/libtvpq.so 2>/dev/null | head
