#!/usr/bin/env python3
import os, sys
sys.path.insert(0, '<project>/re/newos')
R = os.path.expanduser('~/fwdl/repos/allwinner-h713-linux/mainline/patches/kernel')
src = open('<project>/re/newos/18_dtsonly.py').read()
ns = {}
exec(src.split("shutil.rmtree")[0] + "\n" + src[src.index("KEEP ="):src.index("ok = bad")], ns)
for p in sys.argv[1:]:
    txt = open(os.path.join(R, p), errors='replace').read()
    print(p, [t for t, b in ns['sections'](txt) if t.startswith(ns['KEEP'])])
