cd ~/ota-work/vendorlibs
for f in lib/hw/hwcomposer.ares.so lib/libdisplayconfig.so lib/libtvpq.so lib/libhaldisplay.so bin/dispconfig bin/hwcdebug; do echo "== $f"; strings -n4 $f | grep -i -E "keystone|corner|zoom|warp|persist\.|lt|rb" | grep -i -E "keystone|corner|zoom|warp|persist" | sort -u | head -30; done
grep -l -i keystone lib/*.so lib/hw/*.so bin/* bin/hw/* 2>/dev/null
