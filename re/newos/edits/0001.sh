# Linux >= 6.10 (new external-module handling): $(src) is relative for M= builds, so "prefix $(srctree)" points
# into the kernel tree. For external modules make it relative to $(KBUILD_EXTMOD) instead.
K=drivers/gpu/arm/midgard/Kbuild
python3 -I - "$K" <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
old = "src:=$(if $(patsubst /%,,$(src)),$(srctree)/$(src),$(src))\n"
new = """ifeq ($(KBUILD_EXTMOD),)
src:=$(if $(patsubst /%,,$(src)),$(srctree)/$(src),$(src))
else
src:=$(if $(patsubst /%,,$(src)),$(KBUILD_EXTMOD),$(src))
endif
"""
assert s.count(old) == 1, 'src line not found'
open(p, 'w').write(s.replace(old, new))
EOF
