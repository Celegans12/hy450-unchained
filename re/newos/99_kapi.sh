#!/bin/bash
K=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-* | head -1)/include
M=~/build/h713/kbase-r47p0/work/drivers/gpu/arm/midgard
echo "== hrtimer"; grep -nE 'hrtimer_setup\(|\(\*.*function\)\(struct hrtimer|hrtimer_init\(' $K/linux/hrtimer.h $K/linux/hrtimer_types.h | head
echo "== timer"; grep -nE 'del_timer|timer_delete_sync\(|timer_delete\(' $K/linux/timer.h | head
echo "== shrinker"; grep -nE 'shrinker_alloc|shrinker_register|shrinker_free|register_shrinker|private_data' $K/linux/shrinker.h | head
echo "== movable"; grep -rnE '__SetPageMovable|movable_operations|set_movable_ops|PageMovable' $K/linux/migrate.h $K/linux/page-flags.h | head
echo "== fence ops"; grep -nE 'fence_value_str|timeline_value_str' $K/linux/dma-fence.h | head
echo "== fop flags"; grep -nE 'FOP_UNSIGNED_OFFSET|FMODE_UNSIGNED' $K/linux/fs.h | head
echo "== kbase shrinker users"; grep -rnE 'struct shrinker|reclaim\)|->reclaim|\.reclaim' $M --include=*.[ch] | grep -v '^.*://' | head -30
echo "== PAGE_MIGRATION_SUPPORT in build"; grep -rnE 'PAGE_MIGRATION_SUPPORT' $M/Kbuild $M/Makefile $M/Kconfig | head
