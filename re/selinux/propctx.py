#!/usr/bin/env python3
"""Longest-prefix / exact lookup of property names in the July property_contexts files."""
import sys, os
R='~/ota-work/tree/july'
F=['system/system/etc/selinux/plat_property_contexts','system/system/system_ext/etc/selinux/system_ext_property_contexts',
   'product/etc/selinux/product_property_contexts','vendor/etc/selinux/vendor_property_contexts']
ents=[]
for f in F:
    p=os.path.join(R,f)
    if not os.path.exists(p): continue
    for ln in open(p):
        ln=ln.split('#')[0].split()
        if len(ln)>=2: ents.append((ln[0],ln[1],len(ln)>2 and ln[2]=='exact',os.path.basename(f)))
def look(n):
    best=None
    for name,ctx,exact,f in ents:
        if exact:
            if n==name: return (name,ctx,f,'exact')
        elif n.startswith(name) and (best is None or len(name)>len(best[0])): best=(name,ctx,f,'prefix')
    if best is None:
        for name,ctx,exact,f in ents:
            if name=='*': return (name,ctx,f,'default')
    return best
for n in sys.argv[1:]:
    print(n, '->', look(n))
