// Kit smoke test: touches a struct-heavy API so ABI mistakes show up.
#include <linux/module.h>
#include <linux/sched.h>
#include <linux/miscdevice.h>
#include <linux/fs.h>
static int __init hy_init(void)
{
	pr_info("hy450 kit test: comm=%s pid=%d\n", current->comm, task_pid_nr(current));
	return 0;
}
static void __exit hy_exit(void) { pr_info("hy450 kit test: bye\n"); }
module_init(hy_init);
module_exit(hy_exit);
MODULE_LICENSE("GPL");
