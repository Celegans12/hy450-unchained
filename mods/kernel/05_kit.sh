#!/bin/bash
# Assemble the build kit: vanilla 5.4.99 kbuild + stock headers/config/CRCs.
set -e
. <project>/mods/kernel/env.sh
ST=$KB/stock/kheaders
rm -rf $KDIR; cp -a $KB/src/linux-5.4.99 $KDIR; cd $KDIR
cp <project>/mods/kernel/july.config .config
echo "plugin dir: $(${CROSS_COMPILE}gcc -print-file-name=plugin)"; ls $(${CROSS_COMPILE}gcc -print-file-name=plugin)/include/gmp.h 2>&1 | tail -1
# 0) pre-made config outputs so kbuild never runs syncconfig (no flex/bison here).
#    Kbuild flags: drop the per-task SSP gcc plugin (no gmp.h in this toolchain) and stack protector;
#    C code still sees the stock autoconf.h, so struct layouts are unchanged.
mkdir -p include/config
grep -E "^CONFIG_" .config | grep -vE "^CONFIG_(CC_VERSION_TEXT|GCC_VERSION|DTC|SYSTEM_TRUSTED_KEYRING|SYSTEM_TRUSTED_KEYS|MODULE_SIG_KEY)=" > include/config/auto.conf
echo 'CONFIG_GCC_VERSION=100301' >> include/config/auto.conf
grep -E '^CONFIG_[A-Z0-9_]+=[ym]$' include/config/auto.conf | sed -E 's/=y$/=Y/; s/=m$/=M/' > include/config/tristate.conf
echo 'deps_config := ' > include/config/auto.conf.cmd
sleep 1; touch include/config/auto.conf include/config/auto.conf.cmd include/config/tristate.conf
cp -a $ST/include/. include/; cp -a $ST/arch/arm/include/. arch/arm/include/
cp include/generated/asm-offsets.h $KB/stock_asm-offsets.h
# fresh mtimes so nothing looks older than .config, auto.conf* newest
find include/generated include/config arch/arm/include/generated -type f -exec touch {} +; sleep 1; touch include/config/auto.conf include/config/auto.conf.cmd include/config/tristate.conf
# 1) vanilla prepare (generates scripts + plugin); keep log
make -s HOSTCFLAGS="$HOSTCFLAGS" HOSTCXXFLAGS="$HOSTCXXFLAGS" modules_prepare < /dev/null > $KB/prepare.log 2>&1 || { echo PREPARE_FAILED; tail -30 $KB/prepare.log; }
# 2) compare vanilla-generated asm-offsets with stock, then overlay stock headers
diff <(grep -E '^#define' include/generated/asm-offsets.h) <(grep -E '^#define' $KB/stock_asm-offsets.h) > $KB/asmoff.diff && echo "asm-offsets: identical" || { echo "asm-offsets differ:"; head -20 $KB/asmoff.diff; }
cp -a $ST/include/. include/
cp -a $ST/arch/arm/include/. arch/arm/include/
# 3) Module.symvers from stock CRCs (5.4 format: crc sym module export [namespace])
python3 -I <project>/mods/kernel/33_namespaces.py ~/ota-work/apctv/vmx/vmlinux $KB/stock/crcs.txt Module.symvers   # with export types + namespaces
wc -l Module.symvers
grep -m3 -E '^#define (TSK_STACK_CANARY|TI_STACK_CANARY|THREAD_SZ_ORDER)' include/generated/asm-offsets.h
cat include/generated/utsrelease.h
ls scripts/mod/modpost scripts/basic/fixdep scripts/gcc-plugins/*.so 2>&1
