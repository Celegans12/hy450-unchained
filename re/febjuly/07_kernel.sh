O=<project>/re/febjuly/out
A=~/ota-work/kernel-old/kernel.config; B=<project>/re/kernel/july.config
python3 - $A $B > $O/kconfig.diff <<'PY'
import sys,re
def L(f):
    d={}
    for l in open(f,errors='replace'):
        l=l.strip()
        m=re.match(r'(CONFIG_\w+)=(.*)',l)
        if m: d[m.group(1)]=m.group(2)
        m=re.match(r'# (CONFIG_\w+) is not set',l)
        if m: d[m.group(1)]='n'
    return d
a,b=L(sys.argv[1]),L(sys.argv[2])
for k in sorted(set(a)|set(b)):
    if a.get(k,'-')!=b.get(k,'-'): print(f'{k}: {a.get(k,"-")} -> {b.get(k,"-")}')
PY
wc -l $O/kconfig.diff; cat $O/kconfig.diff | head -80
strings ~/ota-work/kernel-old/Image | grep -m2 'Linux version'
strings ~/ota-work/apctv/vmlinux | grep -m2 'Linux version'
