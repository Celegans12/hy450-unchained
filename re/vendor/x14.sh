cd ~/ota-work/vendorlibs
O=<project>/re/vendor
nm -D -C --defined-only lib/vendor.display.config@1.0.so | grep -o "BpHwDisplayConfig::_hidl_[A-Za-z0-9_]*([^)]*)" | sort -u > $O/displayconfig_methods.txt
cat $O/displayconfig_methods.txt | sed 's/BpHwDisplayConfig::_hidl_//;s/android::hardware::IInterface\*, android::hardware::details::HidlInstrumentor\*, //' 
echo; grep -l "vendor.display.config" lib/*.so lib/hw/*.so bin/*  bin/hw/* 2>/dev/null
strings -n4 lib/vendor.display.config@1.0-impl.so | grep -i -E "keystone|corner|zoom|warp|3d|hdr|enhance|overscan|margin|persist|/sys|/dev" | head -40
