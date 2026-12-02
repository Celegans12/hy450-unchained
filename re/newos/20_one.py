#!/usr/bin/env python3
# Dry-run one patch's DT sections against the rebuilt tree and show patch's full output.
import os, sys, subprocess
R = os.path.expanduser('~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel')
W = os.path.expanduser('~/tools/bsp/h713-dts')
src = open('<project>/re/newos/18_dtsonly.py').read()
ns = {}
exec(src.split("shutil.rmtree")[0] + "\n" + src[src.index("KEEP ="):src.index("ok = bad")], ns)
p = sys.argv[1]
txt = open(os.path.join(R, p), errors='replace').read()
sel = ''.join(b for t, b in ns['sections'](txt) if t.startswith(ns['KEEP']))
print(sel[:400])
r = subprocess.run(['patch', '-p1', '--dry-run', '-N', '-r', '-'], cwd=W, input=sel, text=True, capture_output=True)
print(r.stdout, r.stderr)
