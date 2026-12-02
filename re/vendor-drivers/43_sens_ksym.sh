#!/bin/bash
# Show which export section (ksymtab vs ksymtab_gpl) each symbol is in: 43_sens_ksym.sh sym...
. <project>/mods/kernel/env.sh
V=~/ota-work/apctv/vmx/vmlinux
for s in "$@"; do ${CROSS_COMPILE}objdump -t $V | grep -E " __ksymtab_$s\$" ; done
