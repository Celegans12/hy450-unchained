# g29p1: Linux 6.18 compat + Kbuild EXTRA_CFLAGS. g29p1 already handles shrinker_alloc, FOP_UNSIGNED_OFFSET,
# void remove and dma_set_max_seg_size (Rockchip's 6.12 work).
set -e
M=drivers/gpu/arm/bifrost
python3 -I - "$M" <<'EOF'
import sys
M = sys.argv[1]
def edit(path, old, new, count=1):
    s = open(path).read(); n = s.count(old)
    assert n >= 1, f'{path}: pattern not found: {old[:70]!r}'
    if count == 1: assert n == 1, f'{path}: found {n} times: {old[:70]!r}'
    open(path, 'w').write(s.replace(old, new))

# 1. Kbuild: Linux dropped EXTRA_CFLAGS; the out-of-tree Makefile passes -DCONFIG_MALI_* through it
edit(f'{M}/Kbuild', 'subdir-ccflags-y += $(ccflags-y)\n',
'''# Linux dropped EXTRA_CFLAGS support; the out-of-tree Makefile still passes the -DCONFIG_MALI_* defines in it.
ifneq ($(KBUILD_EXTMOD),)
ccflags-y += $(EXTRA_CFLAGS)
endif

subdir-ccflags-y += $(ccflags-y)
''')

# 2. compat header additions
h = 'include/linux/version_compat_defs.h'
s = open(h).read(); i = s.rindex('#endif')
s = s[:i] + r'''
/* ---- Linux 6.18 port (HY450 project) ---- */
#include <linux/vmalloc.h>
#if KERNEL_VERSION(6, 15, 0) <= LINUX_VERSION_CODE
#include <linux/timer.h>
#include <linux/hrtimer.h>
#ifndef del_timer
#define del_timer(t) timer_delete(t)
#define del_timer_sync(t) timer_delete_sync(t)
#endif
/* hrtimer_init() is gone; callers set ->function right after, so start with a no-op callback. */
static inline enum hrtimer_restart kbase_hrtimer_noop(struct hrtimer *t)
{
	return HRTIMER_NORESTART;
}
#define hrtimer_init(t, c, m) hrtimer_setup((t), kbase_hrtimer_noop, (c), (m))
#define hrtimer_init_on_stack(t, c, m) hrtimer_setup_on_stack((t), kbase_hrtimer_noop, (c), (m))
#endif
#if KERNEL_VERSION(6, 16, 0) <= LINUX_VERSION_CODE
/* Non-LRU page migration is no longer open to drivers; kbase page migration stays off in this build. */
#if IS_ENABLED(CONFIG_PAGE_MIGRATION_SUPPORT)
#error "kbase page migration is not supported on Linux >= 6.16"
#endif
#define __SetPageMovable(p, ops) do { (void)(p); (void)(ops); } while (0)
#define __ClearPageMovable(p) do { (void)(p); } while (0)
#endif

''' + s[i:]
open(h, 'w').write(s)

# 3. dma_fence_ops lost fence_value_str
f = f'{M}/mali_kbase_fence_ops.c'
s = open(f).read()
import re
s, n = re.subn(r'\n(\s*)\.fence_value_str = kbase_fence_fence_value_str(,?)([ \t]*\};)?',
               lambda m: f'\n#if KERNEL_VERSION(6, 13, 0) > LINUX_VERSION_CODE\n{m.group(1)}.fence_value_str = kbase_fence_fence_value_str{m.group(2)}\n#endif'
                         + ('\n};' if m.group(3) else ''), s)
assert n >= 1, 'fence_value_str not found'
print('fence_value_str sites:', n)
open(f, 'w').write(s)
print('g0001 edits ok')
EOF
