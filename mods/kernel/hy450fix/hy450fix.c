// SPDX-License-Identifier: GPL-2.0
/*
 * hy450fix - hot-fix module for the Magcubic HY450 stock kernel
 * (5.4.99-00047-g6e7b40416978-dirty #539, July 2025 build only).
 *
 * No code patching: only function pointers the kernel already calls
 * through are swapped, and only in writable memory.
 *
 *  1. prj sysfs fixes (always on):
 *     - bl_duty read/write: NULL deref when the DT has no backlights -> -ENODEV
 *     - blid/fanid write: index stored unchecked -> range-checked
 *     - speedlevel write: unchecked fan index and signed duty clamp -> checked
 *     - all of the above also reject unparsable input (vendor code then used
 *       an uninitialised stack value)
 *  2. Device guard for the physical-memory devices (hidtvreg, cpu_comm, demux,
 *     mcu_comm, bufmem, sunxi_memremap, cedar_dev, cedar_go):
 *     every distinct mmap/ioctl use is recorded in /proc/hy450fix.
 *     Limits are set by writing to /proc/hy450fix and only applied
 *     when "enforce 1" is written. Default: audit only.
 *
 * Load refuses unless the running kernel is exactly the July build and every
 * expected pointer is where our vmlinux says it is. There is no module_exit:
 * reboot without loading it to revert.
 */
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/cdev.h>
#include <linux/mm.h>
#include <linux/namei.h>
#include <linux/proc_fs.h>
#include <linux/seq_file.h>
#include <linux/uaccess.h>
#include <linux/utsname.h>
#include <linux/spinlock.h>
#include <linux/sched.h>
#include <linux/cred.h>
#include <linux/device.h>
#include <linux/string.h>

#define HY "hy450fix: "

static bool guard = true;
module_param(guard, bool, 0444);
MODULE_PARM_DESC(guard, "install the device guard (audit by default)");

/* ---- the July build, from our unstripped vmlinux (no KASLR on ARM32) ---- */
#define UTS_REL "5.4.99-00047-g6e7b40416978-dirty"
#define UTS_VER "#539 SMP PREEMPT Thu Jul 31 19:47:29 CST 2025"

#define PRJ_ATTRS        0xc146b210UL	/* prj_class_attrs[18], .data */
#define PRJ_REPORT_ID    0xc153fce0UL	/* fan index used by speedlevel (.bss) */
#define PRJ_REPORT_BL_ID 0xc153fce4UL	/* backlight index used by bl_duty (.bss) */
#define MEMREMAP_IOCTL   0xc0571964UL	/* sunxi_memremap_ioctl */
#define MEMREMAP_IOCTL_P 0xc1465ed8UL	/* the fops slot holding it, .data */
#define VM_DATA_START    0xc1400000UL	/* .data */
#define VM_DATA_END      0xc14fe32cUL
#define VM_BSS_START     0xc14fe340UL
#define VM_BSS_END       (0xc14fe340UL + 0x59f20UL)

struct prj_expect { int idx; const char *name; unsigned long show, store; };
static const struct prj_expect prj_expect[] = {
	{ 1, "fan2power",  0xc05d8764UL, 0xc05d8c78UL },
	{ 2, "speedlevel", 0xc05d871cUL, 0xc05d9508UL },
	{ 3, "bl_duty",    0xc05d86d4UL, 0xc05d8be4UL },
	{ 4, "blid",       0xc05d869cUL, 0xc05d8b80UL },
	{ 5, "fanid",      0xc05d8664UL, 0xc05d8b1cUL },
};

static bool vm_writable(unsigned long a, size_t n)
{
	return (a >= VM_DATA_START && a + n <= VM_DATA_END) ||
	       (a >= VM_BSS_START && a + n <= VM_BSS_END);
}

/* ---------------------------- 1. prj fixes ---------------------------- */
typedef ssize_t (*show_t)(struct class *, struct class_attribute *, char *);
typedef ssize_t (*store_t)(struct class *, struct class_attribute *, const char *, size_t);

static struct class_attribute *prj_attrs;
static show_t o_bl_duty_show, o_blid_show, o_fanid_show;
static store_t o_bl_duty_store, o_blid_store, o_fanid_store, o_speed_store, o_fan2p_store;
static atomic_t prj_denied = ATOMIC_INIT(0);

/* bl_id_read / fan_id_read print the counts (bl_nums / num_pwms), or fail if
 * the driver has no data. Calling them is safe; they ignore class/attr. */
static long prj_count(show_t f)
{
	char buf[32] = "";
	long v;

	if (f(NULL, NULL, buf) <= 0 || kstrtol(strim(buf), 10, &v))
		return -1;
	return v;
}

static int parse_ul(const char *buf, size_t n, unsigned long *v)
{
	char tmp[24];

	if (n == 0 || n >= sizeof(tmp))
		return -EINVAL;
	memcpy(tmp, buf, n);
	tmp[n] = 0;
	/* same acceptance as the vendor's kstrtoul(buf, 10): no strim */
	if (kstrtoul(tmp, 10, v) || *v > INT_MAX)
		return -EINVAL;
	return 0;
}

static ssize_t deny(const char *what)
{
	atomic_inc(&prj_denied);
	pr_notice_ratelimited(HY "refused %s from %s[%d]\n", what, current->comm,
			      task_pid_nr(current));
	return -EINVAL;
}

static bool bl_index_ok(void)
{
	long n = prj_count(o_blid_show);
	int id = READ_ONCE(*(int *)PRJ_REPORT_BL_ID);

	return n > 0 && id >= 0 && id < n;
}

static ssize_t fx_bl_duty_show(struct class *c, struct class_attribute *a, char *b)
{
	if (!bl_index_ok()) {
		atomic_inc(&prj_denied);
		return -ENODEV;
	}
	return o_bl_duty_show(c, a, b);
}

static ssize_t fx_bl_duty_store(struct class *c, struct class_attribute *a, const char *b, size_t n)
{
	unsigned long v;

	if (!bl_index_ok()) {
		atomic_inc(&prj_denied);
		return -ENODEV;
	}
	if (parse_ul(b, n, &v))
		return deny("bl_duty");
	return o_bl_duty_store(c, a, b, n);
}

static ssize_t fx_blid_store(struct class *c, struct class_attribute *a, const char *b, size_t n)
{
	unsigned long v;

	if (parse_ul(b, n, &v) || (long)v >= prj_count(o_blid_show))
		return deny("blid");
	return o_blid_store(c, a, b, n);
}

static ssize_t fx_fanid_store(struct class *c, struct class_attribute *a, const char *b, size_t n)
{
	unsigned long v;

	if (parse_ul(b, n, &v) || (long)v >= prj_count(o_fanid_show))
		return deny("fanid");
	return o_fanid_store(c, a, b, n);
}

static ssize_t fx_speed_store(struct class *c, struct class_attribute *a, const char *b, size_t n)
{
	unsigned long v;
	long fans = prj_count(o_fanid_show);
	int id = READ_ONCE(*(int *)PRJ_REPORT_ID);

	if (parse_ul(b, n, &v) || id < 0 || id >= fans)
		return deny("speedlevel");
	return o_speed_store(c, a, b, n);	/* vendor clamps >100 itself */
}

static ssize_t fx_fan2p_store(struct class *c, struct class_attribute *a, const char *b, size_t n)
{
	unsigned long v;

	/* "0" is legitimate: the screen-off screensaver (persist.screenoff.enable) and
	 * Bluetooth-speaker mode cut the lamp+fan line this way, and the vendor driver sets
	 * a flag (data+500) that pauses the tach watchdog while it is off. Only garbage
	 * (which made the vendor code use an uninitialised value) is refused. */
	if (parse_ul(b, n, &v))
		return deny("fan2power");
	return o_fan2p_store(c, a, b, n);
}

static int prj_install(void)
{
	struct class_attribute *ca = (struct class_attribute *)PRJ_ATTRS;
	int i;

	if (sizeof(*ca) != 16 || !vm_writable(PRJ_ATTRS, 18 * sizeof(*ca)))
		return -EINVAL;
	for (i = 0; i < ARRAY_SIZE(prj_expect); i++) {
		const struct prj_expect *e = &prj_expect[i];
		struct class_attribute *x = &ca[e->idx];

		if (!x->attr.name || strcmp(x->attr.name, e->name) ||
		    (unsigned long)x->show != e->show ||
		    (unsigned long)x->store != e->store) {
			pr_err(HY "prj attr %d (%s) not as expected, prj fixes skipped\n",
			       e->idx, e->name);
			return -EINVAL;
		}
	}
	prj_attrs = ca;
	o_fan2p_store = ca[1].store;
	o_speed_store = ca[2].store;
	o_bl_duty_show = ca[3].show;  o_bl_duty_store = ca[3].store;
	o_blid_show = ca[4].show;     o_blid_store = ca[4].store;
	o_fanid_show = ca[5].show;    o_fanid_store = ca[5].store;

	pr_info(HY "prj: %ld backlight(s), %ld fan pwm(s)\n",
		prj_count(o_blid_show), prj_count(o_fanid_show));

	smp_wmb();	/* o_* visible before any fx_* can run */
	WRITE_ONCE(ca[1].store, fx_fan2p_store);
	WRITE_ONCE(ca[2].store, fx_speed_store);
	WRITE_ONCE(ca[3].show, fx_bl_duty_show);
	WRITE_ONCE(ca[3].store, fx_bl_duty_store);
	WRITE_ONCE(ca[4].store, fx_blid_store);
	WRITE_ONCE(ca[5].store, fx_fanid_store);
	return 0;
}

/* ---------------------------- 2. device guard ---------------------------- */
enum gmode { G_INPLACE, G_CDEV };

struct gtarget {
	const char *name;	/* short name used in /proc/hy450fix */
	const char *dev;	/* /dev node */
	const char *mod;	/* owning module, NULL = vmlinux */
	const char *sym;	/* fops symbol in that module */
	/* runtime */
	struct file_operations *fops;	/* the table files call through */
	struct file_operations copy;	/* G_CDEV: guarded copy */
	enum gmode how;
	int (*o_mmap)(struct file *, struct vm_area_struct *);
	long (*o_ioctl)(struct file *, unsigned int, unsigned long);
	bool active;
	/* limits, 0 = none */
	unsigned long maxlen, pg_lo, pg_hi;
	bool pg_set;
};

static struct gtarget gt[] = {
	{ "hidtvreg", "/dev/hidtvreg",  "hidtvreg_dev", "hidtvreg_fops" },
	{ "cpu_comm", "/dev/cpu_comm",  "cpu_comm_dev", "cpu_comm_fops" },
	{ "demux",    "/dev/demux",     "demux_dev",    "demux_fops" },
	{ "mcu_comm", "/dev/mcu_comm",  "mcu_comm_dev", "mcu_comm_fops" },
	{ "bufmem",   "/dev/bufmem",    "bufmem_dev",   "bufmem_fops" },
	{ "memremap", "/dev/sunxi_memremap", NULL, NULL },
	{ "cedar",    "/dev/cedar_dev", "sunxi_ve",     "cedardev_fops" },
	{ "cedar_go", "/dev/cedar_go",  "google_ve",    "google_ve_fops" },
};

static bool enforce;

#define NREC 256
struct grec {
	u8 t, op;		/* op: 0 mmap, 1 ioctl */
	u8 denied;
	unsigned int cmd;	/* ioctl cmd */
	unsigned long pg_min, pg_max, len_max;	/* mmap: range seen */
	kuid_t uid;
	char comm[TASK_COMM_LEN];
	unsigned int hits;
};
static struct grec rec[NREC];
static int nrec, rec_dropped;
static DEFINE_SPINLOCK(rec_lock);

static void record(int t, int op, unsigned int cmd, unsigned long pgoff,
		   unsigned long len, bool denied)
{
	char comm[TASK_COMM_LEN];
	kuid_t uid = current_uid();
	unsigned long fl;
	int i;

	get_task_comm(comm, current);
	spin_lock_irqsave(&rec_lock, fl);
	for (i = 0; i < nrec; i++) {
		struct grec *r = &rec[i];

		if (r->t == t && r->op == op && r->cmd == cmd &&
		    r->denied == denied && uid_eq(r->uid, uid) &&
		    !strcmp(r->comm, comm)) {
			r->hits++;
			if (pgoff < r->pg_min)
				r->pg_min = pgoff;
			if (pgoff > r->pg_max)
				r->pg_max = pgoff;
			if (len > r->len_max)
				r->len_max = len;
			goto out;
		}
	}
	if (nrec < NREC) {
		struct grec *r = &rec[nrec++];

		r->t = t; r->op = op; r->cmd = cmd;
		r->pg_min = r->pg_max = pgoff; r->len_max = len;
		r->denied = denied; r->uid = uid; r->hits = 1;
		memcpy(r->comm, comm, sizeof(comm));
	} else {
		rec_dropped++;
	}
out:
	spin_unlock_irqrestore(&rec_lock, fl);
}

static int target_of(struct file *f)
{
	int i;

	for (i = 0; i < ARRAY_SIZE(gt); i++)
		if (gt[i].active && (f->f_op == gt[i].fops || f->f_op == &gt[i].copy))
			return i;
	return -1;
}

static int g_mmap(struct file *f, struct vm_area_struct *vma)
{
	int t = target_of(f);
	struct gtarget *g;
	unsigned long len = vma->vm_end - vma->vm_start, fl;
	bool bad;

	if (t < 0)
		return -ENODEV;	/* cannot happen: only installed on our tables */
	g = &gt[t];
	spin_lock_irqsave(&rec_lock, fl);
	bad = (g->maxlen && len > g->maxlen) ||
	      (g->pg_set && (vma->vm_pgoff < g->pg_lo || vma->vm_pgoff > g->pg_hi));
	spin_unlock_irqrestore(&rec_lock, fl);
	record(t, 0, 0, vma->vm_pgoff, len, bad && enforce);
	if (bad && enforce) {
		pr_notice_ratelimited(HY "denied mmap %s pgoff %#lx len %#lx by %s[%d]\n",
				      g->name, vma->vm_pgoff, len, current->comm,
				      task_pid_nr(current));
		return -EPERM;
	}
	return g->o_mmap(f, vma);
}

static long g_ioctl(struct file *f, unsigned int cmd, unsigned long arg)
{
	int t = target_of(f);

	if (t < 0)
		return -ENOTTY;
	record(t, 1, cmd, 0, 0, false);
	return gt[t].o_ioctl(f, cmd, arg);
}

/* symbol lookup inside a loaded module (kallsyms of that module) */
static unsigned long mod_sym(struct module *m, const char *name)
{
	struct mod_kallsyms *ks = m->kallsyms;
	unsigned int i;

	for (i = 0; i < ks->num_symtab; i++)
		if (!strcmp(ks->strtab + ks->symtab[i].st_name, name))
			return ks->symtab[i].st_value;
	return 0;
}

static bool mod_writable(struct module *m, unsigned long a, size_t n)
{
	unsigned long base = (unsigned long)m->core_layout.base;

	return a >= base + m->core_layout.ro_after_init_size &&
	       a + n <= base + m->core_layout.size;
}

/* Make sure inode->i_cdev is set (it is filled on the first open). */
static struct cdev *dev_cdev(const char *path)
{
	struct path p;
	struct inode *ino;
	struct cdev *cd;

	if (kern_path(path, LOOKUP_FOLLOW, &p))
		return NULL;
	ino = d_inode(p.dentry);
	if (!ino->i_cdev) {
		struct file *f = filp_open(path, O_RDONLY | O_NONBLOCK, 0);

		if (!IS_ERR(f))
			filp_close(f, NULL);
	}
	cd = S_ISCHR(ino->i_mode) ? ino->i_cdev : NULL;
	path_put(&p);
	return cd;
}

static void guard_one(struct gtarget *g)
{
	struct file_operations *fo;
	struct module *m = NULL;
	bool writable;

	if (!g->mod) {
		/* vmlinux sunxi_memremap: fops located by its ioctl slot */
		unsigned long base = MEMREMAP_IOCTL_P -
			offsetof(struct file_operations, unlocked_ioctl);

		fo = (struct file_operations *)base;
		if (!vm_writable(base, sizeof(*fo)) ||
		    (unsigned long)fo->unlocked_ioctl != MEMREMAP_IOCTL) {
			pr_err(HY "%s: fops not as expected, skipped\n", g->name);
			return;
		}
		writable = true;
	} else {
		unsigned long a;

		mutex_lock(&module_mutex);
		m = find_module(g->mod);
		if (m && !try_module_get(m))
			m = NULL;	/* going away */
		mutex_unlock(&module_mutex);
		if (!m) {
			pr_info(HY "%s: module %s not loaded, skipped\n", g->name, g->mod);
			return;
		}
		a = mod_sym(m, g->sym);
		if (!a) {
			pr_err(HY "%s: %s not found, skipped\n", g->name, g->sym);
			module_put(m);
			return;
		}
		fo = (struct file_operations *)a;
		writable = mod_writable(m, a, sizeof(*fo));
		/* the module reference is kept: our table points into it */
	}

	g->fops = fo;
	g->o_mmap = fo->mmap;
	g->o_ioctl = fo->unlocked_ioctl;
	if (!g->o_mmap && !g->o_ioctl)
		return;

	if (writable) {
		g->how = G_INPLACE;
		g->active = true;
		smp_wmb();
		if (g->o_mmap)
			WRITE_ONCE(fo->mmap, g_mmap);
		if (g->o_ioctl)
			WRITE_ONCE(fo->unlocked_ioctl, g_ioctl);
		pr_info(HY "%s: guarded in place\n", g->name);
	} else {
		/* read-only table: point the char device at a guarded copy.
		 * Covers opens from now on; files already open keep the old table. */
		struct cdev *cd = dev_cdev(g->dev);

		if (!cd || cd->ops != fo) {
			pr_err(HY "%s: cdev not found or not using %s, skipped\n",
			       g->name, g->sym);
			return;
		}
		g->copy = *fo;
		if (g->o_mmap)
			g->copy.mmap = g_mmap;
		if (g->o_ioctl)
			g->copy.unlocked_ioctl = g_ioctl;
		g->how = G_CDEV;
		g->active = true;
		smp_wmb();
		WRITE_ONCE(cd->ops, &g->copy);
		pr_info(HY "%s: guarded via cdev copy\n", g->name);
	}
}

/* ---------------------------- /proc/hy450fix ---------------------------- */
static int st_show(struct seq_file *s, void *v)
{
	unsigned long fl;
	int i;

	seq_printf(s, "hy450fix 0.1  prj=%s  denied=%d  guard=%s  enforce=%d\n",
		   prj_attrs ? "on" : "off", atomic_read(&prj_denied),
		   guard ? "on" : "off", enforce);
	for (i = 0; i < ARRAY_SIZE(gt); i++) {
		struct gtarget *g = &gt[i];

		seq_printf(s, "target %-9s %-8s maxlen=%#lx pgoff=%s%#lx-%#lx\n", g->name,
			   !g->active ? "off" : g->how == G_INPLACE ? "inplace" : "cdev",
			   g->maxlen, g->pg_set ? "" : "(none)", g->pg_lo, g->pg_hi);
	}
	seq_puts(s, "# <dev> ioctl <cmd> <uid> <comm> <hits>\n");
	seq_puts(s, "# <dev> mmap <pgoff_min>-<pgoff_max> <max_len> <uid> <comm> <hits> [DENIED]\n");
	spin_lock_irqsave(&rec_lock, fl);
	for (i = 0; i < nrec; i++) {
		struct grec *r = &rec[i];

		if (r->op)
			seq_printf(s, "%s ioctl %#x %u %s %u\n", gt[r->t].name, r->cmd,
				   from_kuid(&init_user_ns, r->uid), r->comm, r->hits);
		else
			seq_printf(s, "%s mmap %#lx-%#lx %#lx %u %s %u%s\n", gt[r->t].name,
				   r->pg_min, r->pg_max, r->len_max,
				   from_kuid(&init_user_ns, r->uid),
				   r->comm, r->hits, r->denied ? " DENIED" : "");
	}
	if (rec_dropped)
		seq_printf(s, "# %d records dropped (table full)\n", rec_dropped);
	spin_unlock_irqrestore(&rec_lock, fl);
	return 0;
}

static int st_open(struct inode *i, struct file *f)
{
	return single_open(f, st_show, NULL);
}

/* commands: "enforce 0|1"
 *           "limit <name> <maxlen> [<pgoff_lo> <pgoff_hi>]"   (maxlen 0 = none)
 *           "clear"  (empty the record table) */
static ssize_t st_write(struct file *f, const char __user *ub, size_t n, loff_t *pos)
{
	char buf[96], name[16];
	unsigned long a, lo, hi;
	int i, k, e;

	if (n >= sizeof(buf))
		return -EINVAL;
	if (copy_from_user(buf, ub, n))
		return -EFAULT;
	buf[n] = 0;
	strim(buf);
	if (sscanf(buf, "enforce %d", &e) == 1) {
		enforce = e != 0;
		pr_info(HY "enforce=%d set by %s\n", enforce, current->comm);
		return n;
	}
	if (!strcmp(buf, "clear")) {
		unsigned long fl;

		spin_lock_irqsave(&rec_lock, fl);
		nrec = 0;
		rec_dropped = 0;
		spin_unlock_irqrestore(&rec_lock, fl);
		return n;
	}
	k = sscanf(buf, "limit %15s %li %li %li", name, &a, &lo, &hi);
	if (k == 2 || k == 4) {
		for (i = 0; i < ARRAY_SIZE(gt); i++) {
			unsigned long fl;

			if (strcmp(gt[i].name, name))
				continue;
			spin_lock_irqsave(&rec_lock, fl);
			gt[i].maxlen = a;
			gt[i].pg_set = k == 4;
			gt[i].pg_lo = k == 4 ? lo : 0;
			gt[i].pg_hi = k == 4 ? hi : 0;
			spin_unlock_irqrestore(&rec_lock, fl);
			return n;
		}
	}
	return -EINVAL;
}

static const struct file_operations st_fops = {
	.owner = THIS_MODULE,
	.open = st_open,
	.read = seq_read,
	.llseek = seq_lseek,
	.release = single_release,
	.write = st_write,
};

/* ---------------------------- init ---------------------------- */
static int __init hy_init(void)
{
	struct new_utsname *u = &init_uts_ns.name;
	int i;

	if (strcmp(u->release, UTS_REL) || strcmp(u->version, UTS_VER)) {
		pr_err(HY "kernel '%s' '%s' is not the July build, not loading\n",
		       u->release, u->version);
		return -ENODEV;
	}

	if (prj_install())
		pr_err(HY "prj fixes not installed\n");
	else
		pr_info(HY "prj fixes installed\n");

	if (guard)
		for (i = 0; i < ARRAY_SIZE(gt); i++)
			guard_one(&gt[i]);

	if (!proc_create("hy450fix", 0600, NULL, &st_fops))
		pr_err(HY "/proc/hy450fix not created\n");
	return 0;
}
module_init(hy_init);
/* no module_exit: swapped pointers may still be in use; reboot to revert */

MODULE_LICENSE("GPL");
/* kern_path is exported in this namespace on the stock (ACK 5.4) kernel */
MODULE_IMPORT_NS(VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver);
MODULE_DESCRIPTION("HY450 stock-kernel hot-fixes (prj sysfs, device guard)");
MODULE_VERSION("0.1");
