# Linux 6.18 API compatibility for kbase r47p0 (JM). Verified against 6.18.38 headers only; version gates are the
# release where the old API disappeared as far as known, tests were only done on 6.18.
set -e
M=drivers/gpu/arm/midgard
python3 -I - "$M" <<'EOF'
import sys, re
M = sys.argv[1]
def edit(path, old, new, count=1):
    s = open(path).read()
    n = s.count(old)
    assert n >= 1, f'{path}: pattern not found: {old[:60]!r}'
    if count == 1: assert n == 1, f'{path}: pattern found {n} times: {old[:60]!r}'
    open(path, 'w').write(s.replace(old, new))

# 1. compat header: renamed/removed helpers
h = 'include/linux/version_compat_defs.h'
s = open(h).read()
i = s.rindex('#endif')
s = s[:i] + r'''
/* ---- Linux 6.18 port (HY450 project) ---- */
#include <linux/vmalloc.h>
#if KERNEL_VERSION(6, 12, 0) <= LINUX_VERSION_CODE
#ifndef no_llseek
#define no_llseek noop_llseek
#endif
#endif
#if KERNEL_VERSION(6, 15, 0) <= LINUX_VERSION_CODE
#include <linux/timer.h>
#include <linux/hrtimer.h>
#define del_timer(t) timer_delete(t)
#define del_timer_sync(t) timer_delete_sync(t)
/* hrtimer_init() is gone; callers set ->function right after, so start with a no-op callback. */
static inline enum hrtimer_restart kbase_hrtimer_noop(struct hrtimer *t)
{
	return HRTIMER_NORESTART;
}
#define hrtimer_init(t, c, m) hrtimer_setup((t), kbase_hrtimer_noop, (c), (m))
#define hrtimer_init_on_stack(t, c, m) hrtimer_setup_on_stack((t), kbase_hrtimer_noop, (c), (m))
#endif
#if KERNEL_VERSION(6, 16, 0) <= LINUX_VERSION_CODE
/* Non-LRU page migration is no longer open to drivers. Page migration support stays off in this build. */
#if IS_ENABLED(CONFIG_PAGE_MIGRATION_SUPPORT)
#error "kbase page migration is not supported on Linux >= 6.16"
#endif
#define __SetPageMovable(p, ops) do { (void)(p); (void)(ops); } while (0)
#define __ClearPageMovable(p) do { (void)(p); } while (0)
#endif

''' + s[i:]
open(h, 'w').write(s)

# 2. shrinkers: allocated with shrinker_alloc() since 6.7 (register_shrinker removed)
d = f'{M}/mali_kbase_defs.h'
edit(d, '\tstruct shrinker reclaim;',
     '#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE\n\tstruct shrinker *reclaim;\n#else\n\tstruct shrinker reclaim;\n#endif',
     count=2)

p = f'{M}/mali_kbase_mem_pool.c'
edit(p, '\tpool = container_of(s, struct kbase_mem_pool, reclaim);',
     '#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE\n\tpool = s->private_data;\n#else\n\tpool = container_of(s, struct kbase_mem_pool, reclaim);\n#endif',
     count=2)
edit(p, '''	pool->reclaim.count_objects = kbase_mem_pool_reclaim_count_objects;
	pool->reclaim.scan_objects = kbase_mem_pool_reclaim_scan_objects;
	pool->reclaim.seeks = DEFAULT_SEEKS;
	/* Kernel versions prior to 3.1 :
	 * struct shrinker does not define batch
	 */
	pool->reclaim.batch = 0;
#if KERNEL_VERSION(6, 0, 0) > LINUX_VERSION_CODE''',
'''#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE
	pool->reclaim = shrinker_alloc(0, "mali-mem-pool");
	if (!pool->reclaim)
		return -ENOMEM;
	pool->reclaim->count_objects = kbase_mem_pool_reclaim_count_objects;
	pool->reclaim->scan_objects = kbase_mem_pool_reclaim_scan_objects;
	pool->reclaim->seeks = DEFAULT_SEEKS;
	pool->reclaim->batch = 0;
	pool->reclaim->private_data = pool;
	shrinker_register(pool->reclaim);
#else
	pool->reclaim.count_objects = kbase_mem_pool_reclaim_count_objects;
	pool->reclaim.scan_objects = kbase_mem_pool_reclaim_scan_objects;
	pool->reclaim.seeks = DEFAULT_SEEKS;
	/* Kernel versions prior to 3.1 :
	 * struct shrinker does not define batch
	 */
	pool->reclaim.batch = 0;
#endif
#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE
#elif KERNEL_VERSION(6, 0, 0) > LINUX_VERSION_CODE''')
edit(p, '\tunregister_shrinker(&pool->reclaim);',
     '#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE\n\tshrinker_free(pool->reclaim);\n#else\n\tunregister_shrinker(&pool->reclaim);\n#endif')

l = f'{M}/mali_kbase_mem_linux.c'
s = open(l).read()
n = s.count('container_of(s, struct kbase_context, reclaim)')
assert n >= 1, 'mem_linux container_of not found'
s = s.replace('container_of(s, struct kbase_context, reclaim)', 'kbase_shrinker_to_kctx(s)')
anchor = 'static unsigned long kbase_mem_evictable_reclaim_count_objects('
i = s.index(anchor); i = s.rindex('/**', 0, i)
s = s[:i] + '''static inline struct kbase_context *kbase_shrinker_to_kctx(struct shrinker *s)
{
#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE
	return s->private_data;
#else
	return container_of(s, struct kbase_context, reclaim);
#endif
}

''' + s[i:]
open(l, 'w').write(s)
edit(l, '''	kctx->reclaim.count_objects = kbase_mem_evictable_reclaim_count_objects;
	kctx->reclaim.scan_objects = kbase_mem_evictable_reclaim_scan_objects;
	kctx->reclaim.seeks = DEFAULT_SEEKS;
	/* Kernel versions prior to 3.1 :
	 * struct shrinker does not define batch
	 */
#if KERNEL_VERSION(6, 0, 0) > LINUX_VERSION_CODE''',
'''#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE
	kctx->reclaim = shrinker_alloc(0, "mali-mem");
	if (!kctx->reclaim)
		return -ENOMEM;
	kctx->reclaim->count_objects = kbase_mem_evictable_reclaim_count_objects;
	kctx->reclaim->scan_objects = kbase_mem_evictable_reclaim_scan_objects;
	kctx->reclaim->seeks = DEFAULT_SEEKS;
	kctx->reclaim->private_data = kctx;
	shrinker_register(kctx->reclaim);
#else
	kctx->reclaim.count_objects = kbase_mem_evictable_reclaim_count_objects;
	kctx->reclaim.scan_objects = kbase_mem_evictable_reclaim_scan_objects;
	kctx->reclaim.seeks = DEFAULT_SEEKS;
	/* Kernel versions prior to 3.1 :
	 * struct shrinker does not define batch
	 */
#endif
#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE
#elif KERNEL_VERSION(6, 0, 0) > LINUX_VERSION_CODE''')
edit(l, '\tunregister_shrinker(&kctx->reclaim);',
     '#if KERNEL_VERSION(6, 7, 0) <= LINUX_VERSION_CODE\n\tshrinker_free(kctx->reclaim);\n#else\n\tunregister_shrinker(&kctx->reclaim);\n#endif')

# 3. dma_fence_ops lost fence_value_str
f = f'{M}/mali_kbase_fence_ops.c'
edit(f, '''					       .enable_signaling = kbase_fence_enable_signaling,
					       .fence_value_str = kbase_fence_fence_value_str };''',
'''					       .enable_signaling = kbase_fence_enable_signaling,
#if KERNEL_VERSION(6, 13, 0) > LINUX_VERSION_CODE
					       .fence_value_str = kbase_fence_fence_value_str
#endif
};''')

# 4. FMODE_UNSIGNED_OFFSET -> FOP_UNSIGNED_OFFSET (6.12), platform remove() returns void (6.11)
c = f'{M}/mali_kbase_core_linux.c'
edit(c, '\tfilp->f_mode |= FMODE_UNSIGNED_OFFSET;',
     '#if KERNEL_VERSION(6, 12, 0) > LINUX_VERSION_CODE\n\tfilp->f_mode |= FMODE_UNSIGNED_OFFSET;\n#endif')
s = open(c).read()
m = re.search(r'static const struct file_operations kbase_fops = \{\n', s)
assert m, 'kbase_fops not found'
s = s[:m.end()] + '#if KERNEL_VERSION(6, 12, 0) <= LINUX_VERSION_CODE\n\t.fop_flags = FOP_UNSIGNED_OFFSET,\n#endif\n' + s[m.end():]
open(c, 'w').write(s)
edit(c, 'static struct platform_driver kbase_platform_driver = {\n',
'''#if KERNEL_VERSION(6, 11, 0) <= LINUX_VERSION_CODE
static void kbase_platform_device_remove_void(struct platform_device *pdev)
{
	kbase_platform_device_remove(pdev);
}
#endif

static struct platform_driver kbase_platform_driver = {
''')
edit(c, '\t.remove = kbase_platform_device_remove,',
     '#if KERNEL_VERSION(6, 11, 0) <= LINUX_VERSION_CODE\n\t.remove = kbase_platform_device_remove_void,\n#else\n\t.remove = kbase_platform_device_remove,\n#endif')
# 5. dma_set_max_seg_size() returns void since 6.12
dv = f'{M}/device/mali_kbase_device.c'
edit(dv, '''	if (kbdev->dev->dma_parms)
		err = dma_set_max_seg_size(kbdev->dev, UINT_MAX);''',
'''	if (kbdev->dev->dma_parms)
#if KERNEL_VERSION(6, 12, 0) <= LINUX_VERSION_CODE
		dma_set_max_seg_size(kbdev->dev, UINT_MAX);
#else
		err = dma_set_max_seg_size(kbdev->dev, UINT_MAX);
#endif''')

# 6. Amlogic widened the DVFS utilisation hook to devfreq builds; only call it with Arm's own DVFS (as upstream Arm)
mt = f'{M}/backend/gpu/mali_kbase_pm_metrics.c'
edit(mt, '\tkbase_platform_dvfs_event(kbdev, utilisation, util_gl_share, util_cl_share);',
     '#if defined(CONFIG_MALI_MIDGARD_DVFS) || defined(CONFIG_AMLOGIC_MODIFY)\n\tkbase_platform_dvfs_event(kbdev, utilisation, util_gl_share, util_cl_share);\n#endif')
print('0002 edits ok')
EOF
