#!/bin/bash
# Fetch the few upstream dt-bindings headers the H713 dtsi needs (Linux v6.18, kernel.org stable), then
# apply the project's 0027 hunks for them. Plain text headers; read-only use for an offline dtc check.
set -e
D=~/tools/bsp/dtb-inc; mkdir -p $D/dt-bindings/clock $D/dt-bindings/reset
B='https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/include/dt-bindings'
for f in clock/sun20i-d1-r-ccu.h reset/sun20i-d1-r-ccu.h clock/sun6i-rtc.h; do
  curl -fsSL "$B/$f?h=v6.18" -o $D/dt-bindings/$f && echo "got $f ($(wc -l < $D/dt-bindings/$f) lines)"
done
cd ~/tools/bsp && mkdir -p inc-apply && cd inc-apply && rm -rf include && mkdir -p include && cp -r $D/dt-bindings include/
python3 - <<'EOF'
import os, subprocess
R = os.path.expanduser('~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel')
src = open('<project>/re/newos/18_dtsonly.py').read()
ns = {}
exec(src.split("shutil.rmtree")[0] + "\n" + src[src.index("KEEP ="):src.index("ok = bad")], ns)
txt = open(os.path.join(R, '0027-clk-sunxi-ng-d1-r-add-r-pwm-gate-and-reset.patch'), errors='replace').read()
sel = ''.join(b for t, b in ns['sections'](txt) if t.startswith('include/dt-bindings/'))
r = subprocess.run(['patch', '-p1', '--no-backup-if-mismatch'], input=sel, text=True, capture_output=True)
print(r.stdout.strip())
EOF
cp -r include/dt-bindings/* $D/dt-bindings/
grep -n "R_PWM" $D/dt-bindings/*/sun20i-d1-r-ccu.h
