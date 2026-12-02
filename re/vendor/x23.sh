W=~/ota-work/julyx; cd $W
for l in slib/*.so; do echo "== $l"; strings -n4 $l | grep -v -E "^_Z|^\.|GLIBC|LIBC|^lib.*\.so$" | grep -E "[a-z][A-Z]|/|%s|softwinner|aw\.|mount|prop" | head -45 | tr '\n' '|'; echo; done | cut -c1-2000
grep -rh -E "systemmix|gpio|isomount" sys/etc/selinux/*contexts* vendor/etc/selinux/*contexts* 2>/dev/null | head
