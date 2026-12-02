# Source me: build environment for HY450 stock-kernel modules
export KB=~/kbuild
export KDIR=$KB/kdir
export ARCH=arm
export CROSS_COMPILE=$KB/src/gcc-arm-10.3-2021.07-x86_64-arm-none-linux-gnueabihf/bin/arm-none-linux-gnueabihf-
export T=$KB/tools/root
export PATH=$T/usr/bin:$PATH
export BISON_PKGDATADIR=$T/usr/share/bison M4=$T/usr/bin/m4
export LD_LIBRARY_PATH=$T/usr/lib/x86_64-linux-gnu
export HOSTCFLAGS="-I$T/usr/include -I$T/usr/include/x86_64-linux-gnu"
export HOSTCXXFLAGS="$HOSTCFLAGS -include algorithm -include utility"
