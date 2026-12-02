#!/bin/bash
# Fetch Arm kbase r47p0 (Google Nest mirror) and compare its devicetree platform with Rockchip's (vanilla Arm?).
set -e
B=~/build/h713/kbase-r47p0; mkdir -p $B; cd $B
[ -s mali-r47p0.tar.gz ] || curl -fL -sS -o mali-r47p0.tar.gz "https://nest-open-source.googlesource.com/manifest_repos/mali-driver/+archive/refs/heads/main/bifrost/r47p0.tar.gz"
sha256sum mali-r47p0.tar.gz | cut -c1-16
[ -d src ] || { mkdir src; tar -xzf mali-r47p0.tar.gz -C src; }
ls src src/kernel 2>/dev/null | head
M=$(dirname $(find src -name mali_kbase_core_linux.c | head -1)); echo "kbase dir: $M"
grep -m1 MALI_RELEASE_NAME $M/Kbuild
grep -rhE 'define BASE_UK_VERSION_(MAJOR|MINOR)' $(find src -name mali_kbase_jm_ioctl.h) | tr '\n' ' '; echo
ls $M/platform; ls $M/platform/devicetree
echo "== amlogic/meson references in devicetree platform"; grep -rlniE 'meson|amlogic|aml_' $M/platform/devicetree | head
echo "== rockchip devicetree platform files"; ls ~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost/platform/devicetree
grep -rlniE 'rockchip|rk_' ~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost/platform/devicetree | head
echo "== vendor-specific includes in r47p0 core (outside platform/)"
grep -rhoE '#include <(soc|linux)/(amlogic|meson|rockchip)[^>]*>' $M --include=*.[ch] | grep -v '/platform/' | sort | uniq -c
grep -rlE 'amlogic|meson' $M --include=*.[ch] | grep -v /platform/ | head
