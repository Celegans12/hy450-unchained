#!/bin/bash
# Sparse clone of Rockchip's kernel (develop-6.12): only the Mali kbase + its helper drivers and uapi headers.
set -e
D=~/build/h713/kbase-g29p1; mkdir -p $D; cd $D
if [ ! -d rk/.git ]; then
  git clone -q --depth 1 --filter=blob:none --sparse -b develop-6.12 https://github.com/rockchip-linux/kernel.git rk
  cd rk
  git sparse-checkout set --no-cone drivers/gpu/arm/bifrost drivers/base/arm include/uapi/gpu/arm/bifrost include/linux/mali_arbiter_interface.h \
      include/linux/memory_group_manager.h include/linux/priority_control_manager.h include/linux/protected_memory_allocator.h \
      include/linux/protected_mode_switcher.h include/linux/version_compat_defs.h include/linux/mali_hw_access.h
  cd ..
fi
cd rk; git log -1 --format='%h %cd %s' --date=short
du -sh drivers/gpu/arm/bifrost drivers/base/arm include/uapi/gpu/arm/bifrost 2>/dev/null
ls include/linux 2>/dev/null
grep -m1 MALI_RELEASE_NAME drivers/gpu/arm/bifrost/Kbuild
ls drivers/gpu/arm/bifrost/platform
echo "== KCONFIG options"; grep -E '^config ' drivers/gpu/arm/bifrost/Kconfig | head -60 | tr '\n' ' '; echo
echo "== of_match"; grep -rn 'arm,mali' drivers/gpu/arm/bifrost/mali_kbase_core_linux.c | head
echo "== irq names"; grep -rnE '"(JOB|MMU|GPU|job|mmu|gpu)"' drivers/gpu/arm/bifrost/*.c drivers/gpu/arm/bifrost/device/*.c 2>/dev/null | head
echo "== our kernel tree"
K=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1); echo $K
ls $K | head -40; ls -la $K/.config $K/Module.symvers 2>&1 | head; ls ~/build/h713/mainline/build/ | head -30
