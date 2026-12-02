V=~/ota-work/apctv/vmx/vmlinux
arm-linux-gnueabi-nm $V | grep -iE " t .*(reboot|restart)" | grep -viE "^.{11}(t|T) (sys_|__arm|kernel_|emergency|ctrl_alt|orderly|machine_|do_kernel|migrate|deferred|hw_failure|poweroff)" | head -40
