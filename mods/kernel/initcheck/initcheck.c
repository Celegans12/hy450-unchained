// Prints whether init_on_alloc / init_on_free are active, then refuses to stay loaded.
#include <linux/module.h>
#include <linux/mm.h>
#include <linux/jump_label.h>

static int __init ic_init(void)
{
	pr_info("initcheck: init_on_alloc=%d init_on_free=%d\n",
		static_key_enabled(&init_on_alloc) ? 1 : 0,
		static_key_enabled(&init_on_free) ? 1 : 0);
	return -EAGAIN;	/* report and unload immediately */
}
module_init(ic_init);
MODULE_LICENSE("GPL");
