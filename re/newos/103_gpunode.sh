#!/bin/bash
# GPU node of our HY450 DTB vs what kbase r47p0 reads (compatible, interrupts, clocks, resets, power domain, supply,
# OPP table), and what the generic devicetree platform does with clocks.
DTB=<project>/mods/mainline-hy450/out/sun50i-h713-hy450.dtb
podman start h713-build >/dev/null 2>&1
cp $DTB ~/build/h713/.hy450.dtb
podman exec h713-build bash -c 'dtc -I dtb -O dts -q /work/.hy450.dtb' > /tmp/hy450.dts
podman kill h713-build >/dev/null 2>&1; rm -f ~/build/h713/.hy450.dtb
awk '/gpu@/{f=1} f{print} f&&/^\t\t};/{exit}' /tmp/hy450.dts
echo "== OPP table referenced"; P=$(awk '/gpu@/{f=1} f&&/operating-points-v2/{print; exit}' /tmp/hy450.dts | grep -oE '0x[0-9a-f]+'); echo "phandle $P"
awk -v p="$P" '$0 ~ "phandle = <"p">" {print "found at line " NR}' /tmp/hy450.dts
grep -nE 'opp-table-gpu|gpu-opp|opp-[0-9]+ \{' /tmp/hy450.dts | head
M=~/build/h713/kbase-r47p0/work/drivers/gpu/arm/midgard
echo "== kbase: regulator / clock / opp names"
grep -nE 'regulator_get|of_clk_get|clk_get|"mali"|supply|operating-points|dev_pm_opp_of_add_table|devm_pm_opp' $M/mali_kbase_core_linux.c $M/backend/gpu/mali_kbase_devfreq.c 2>/dev/null | head -20
