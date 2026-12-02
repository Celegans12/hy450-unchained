#!/usr/bin/env python3
"""Which logged denials remain after the draft rule + planned relabels? (offline simulation)"""
import re, sys
sys.argv = ['cilq.py', 'noop']
exec(open('<project>/re/selinux/cilq.py').read().split("if __name__ == '__main__':")[0])
RULE = '<project>/re/selinux/sepolicy.rule.draft'
extra = []
for raw in open(RULE):
    ln = raw.split('#')[0].strip()
    if not ln.startswith('allow '): continue
    toks = re.findall(r'\{|\}|[^\s{}]+', ln)
    grp = []; cur = None
    for t in toks:
        if t == '{': cur = []
        elif t == '}': grp.append(cur); cur = None
        elif cur is not None: cur.append(t)
        else: grp.append([t])
    for s in grp[1]:
        for t in grp[2]:
            for c in grp[3]:
                for p in grp[4]: extra.append((s, t, c, p))
extra = set(extra)
RELABEL = [(r'/sys/class/prj/|name="(gpios|fan2power|CameraGpio)"', 'hy450_sysfs_prj'),
           (r'code_prj', 'hy450_sysfs_ro'), (r'hctosys', 'sysfs_rtc')]
seen = set()
for f in sys.argv_files if False else ['/tmp/avc-all.txt']:
    for line in open(f, errors='replace'):
        m = AVC.search(line)
        if not m: continue
        s, t, c = m.group(2), m.group(3), m.group(4)
        for pat, nt in RELABEL:
            if re.search(pat, line) and t == 'sysfs': t = nt
        for p in m.group(1).split():
            k = (s, t, c, p)
            if k in seen: continue
            seen.add(k)
            ok = allowed(s, t, c, p) or k in extra
            print(('covered  ' if ok else 'REMAINS  ') + ' '.join(k))
