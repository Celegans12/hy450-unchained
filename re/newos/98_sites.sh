#!/bin/bash
M=~/build/h713/kbase-r47p0/work/drivers/gpu/arm/midgard
show(){ echo "=== $1:$2"; sed -n "$(( $2-${3:-6} )),$(( $2+${4:-6} ))p" $M/$1; }
show mali_kbase_mem_pool.c 557 14 4
show mali_kbase_mem_linux.c 778 14 8
show mali_kbase_mem_migrate.c 91 10 3
show mali_kbase_fence_ops.c 92 6 3
show mali_kbase_core_linux.c 808 6 3
show mali_kbase_core_linux.c 6364 4 2
grep -n 'kbase_platform_device_remove' $M/mali_kbase_core_linux.c | head
echo "=== who includes version_compat_defs.h"; grep -rl 'version_compat_defs.h' $M | wc -l; grep -n 'version_compat_defs' $M/mali_kbase.h $M/mali_kbase_defs.h
echo "=== mem_migrate guard"; grep -nE '^#(if|ifdef|ifndef|else|endif)|PAGE_MIGRATION|kbase_is_page_migration_enabled' $M/mali_kbase_mem_migrate.h | head -20
grep -nE 'shrinker' ~/build/h713/kbase-r47p0/work/include/linux/version_compat_defs.h | head
