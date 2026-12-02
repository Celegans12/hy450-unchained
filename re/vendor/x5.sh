cd ~/ota-work/vendorlibs
ls lib | grep -i -E "tv|homlet|display.config|aw\.|sunxi|pq|keystone|projector" 
L=$(ls lib/vendor.aw.homlet.tvsystem.tvserver@1.0*.so 2>/dev/null | head -1); echo LIB=$L
nm -D --defined-only -C $L | grep -o "BpHwTvServer::_hidl_[A-Za-z0-9_]*" | sort -u > <project>/re/vendor/tvserver_methods.txt
wc -l <project>/re/vendor/tvserver_methods.txt
readelf -d bin/hw/tvserver | grep NEEDED
