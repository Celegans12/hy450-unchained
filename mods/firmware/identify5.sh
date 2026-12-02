V=<project>/device-audit/verity_root.py; W=~/ota-work/apctv
S=f09f842da0249cd2e2148e7b497311d795987cb8883a0c3734fe3de4f6a2fc3e
echo "system  expect 2ab435674092c3998bb7cce0fa97c7866440bf45 got $(python3 $V $W/lp/system_a.img 235618 $S sha1)"
echo "vendor  expect d365b105d2d2c988e5d2113a45d4615c6a9c41cc got $(python3 $V $W/lp/vendor_a.img 27461 $S sha1)"
echo "product expect 2052b66ed0cced33393100aadb2460a79ec12763 got $(python3 $V $W/lp/product_a.img 129412 $S sha1)"
cd $W && mkdir -p vmx && tar -xf vmlinux -C vmx && file vmx/vmlinux && echo "symbols: $(nm vmx/vmlinux 2>/dev/null | wc -l)" && strings -n 20 vmx/vmlinux | grep -m1 'Linux version'
