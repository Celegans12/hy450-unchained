#!/bin/bash
S=~/build/h713/kbase-r47p0/src; F=$S/kernel/drivers/gpu/arm/midgard/mmu/mali_kbase_mmu.c
sed -n '/^@@/,$p' $S/cve_patches/CVE-2024-2937.diff
echo "=========== our code: find anchor"
n=$(grep -n 'kbase_mmu_update_and_free_parent_pgds\|mmu_page_migration_transaction_begin\|kbase_mmu_migrate_page' $F | head -5); echo "$n"
L=$(grep -n '^int kbase_mmu_migrate_page' $F | cut -d: -f1); echo "kbase_mmu_migrate_page at $L"
