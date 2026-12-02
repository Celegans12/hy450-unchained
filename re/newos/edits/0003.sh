# Kbuild no longer honours EXTRA_CFLAGS; kbase's out-of-tree Makefile still passes its -DCONFIG_MALI_* defines
# through it. Feed them into ccflags-y for external builds.
K=drivers/gpu/arm/midgard/Kbuild
python3 -I - "$K" <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
old = "subdir-ccflags-y += $(ccflags-y)\n"
new = """# Linux dropped EXTRA_CFLAGS support; the out-of-tree Makefile still passes the -DCONFIG_MALI_* defines in it.
ifneq ($(KBUILD_EXTMOD),)
ccflags-y += $(EXTRA_CFLAGS)
endif

subdir-ccflags-y += $(ccflags-y)
"""
assert s.count(old) == 1, 'subdir-ccflags line not found exactly once'
open(p, 'w').write(s.replace(old, new))
EOF
