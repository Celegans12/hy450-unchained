#!/usr/bin/env python3
"""Tiny CIL policy query tool (no setools on this box).

Loads plat + mapping/30.0 + system_ext + product + vendor CIL of the July tree, resolves
typeattributesets (incl. and/not/all expressions) and answers:
  allow SRC TGT CLASS PERM        -> is it allowed? which rules?
  rules SRC [TGT] [CLASS]         -> allow/dontaudit rules whose source covers SRC (and TGT)
  attrs TYPE                      -> attributes of TYPE
  members ATTR                    -> types in ATTR
  tt SRC                          -> typetransition rules for SRC
  denials FILE                    -> check every avc line of FILE against the CIL policy
Usage: python3 cilq.py <cmd> args...
"""
import re, sys, os, itertools
from collections import defaultdict

ROOT = '~/ota-work/tree/july'
FILES = [
    'system/system/etc/selinux/plat_sepolicy.cil',
    'system/system/etc/selinux/mapping/30.0.cil',
    'system/system/system_ext/etc/selinux/system_ext_sepolicy.cil',
    'system/system/system_ext/etc/selinux/mapping/30.0.cil',
    'product/etc/selinux/product_sepolicy.cil',
    'product/etc/selinux/mapping/30.0.cil',
    'vendor/etc/selinux/plat_pub_versioned.cil',
    'vendor/etc/selinux/vendor_sepolicy.cil',
]

def tokenize(s):
    s = re.sub(r';[^\n]*', '', s)
    return re.findall(r'\(|\)|"[^"]*"|[^\s()]+', s)

def parse(tokens):
    stack = [[]]
    for t in tokens:
        if t == '(':
            stack.append([])
        elif t == ')':
            x = stack.pop(); stack[-1].append(x)
        else:
            stack[-1].append(t)
    return stack[0]

types = set(); attrs = set()
attrsets = defaultdict(list)   # attr -> list of expressions
rules = []                     # (kind, src, tgt, cls, perms)
tts = []
classperms_sets = {}

for f in FILES:
    p = os.path.join(ROOT, f)
    if not os.path.exists(p):
        continue
    for st in parse(tokenize(open(p).read())):
        if not isinstance(st, list) or not st: continue
        k = st[0]
        if k == 'type': types.add(st[1])
        elif k == 'typeattribute': attrs.add(st[1])
        elif k == 'typeattributeset': attrsets[st[1]].append(st[2])
        elif k in ('allow', 'dontaudit', 'auditallow', 'neverallow'):
            cp = st[3]
            if isinstance(cp, list) and len(cp) == 2:
                cls, perms = cp[0], cp[1]
                if isinstance(perms, list) and perms and perms[0] == 'all':
                    perms = ['*']
                elif isinstance(perms, list) and perms and perms[0] in ('not', 'and', 'or'):
                    perms = ['*expr*']
                rules.append((k, st[1], st[2], cls, set(perms) if isinstance(perms, list) else {perms}, f))
        elif k == 'typetransition':
            tts.append(st[1:] + [f])

memo = {}
def expand(name, seen=None):
    """Return set of concrete types for a type/attribute name."""
    if name in memo: return memo[name]
    if seen is None: seen = set()
    if name in seen: return set()
    seen = seen | {name}
    if name not in attrsets:
        r = {name}
    else:
        r = set()
        for e in attrsets[name]:
            r |= eval_expr(e, seen)
    memo[name] = r
    return r

def eval_expr(e, seen):
    if isinstance(e, str):
        return expand(e, seen)
    if not e: return set()
    if e[0] == 'and':
        return eval_expr(e[1], seen) & eval_expr(e[2], seen)
    if e[0] == 'or':
        return eval_expr(e[1], seen) | eval_expr(e[2], seen)
    if e[0] == 'not':
        return set(types) - eval_expr(e[1], seen)
    if e[0] == 'all':
        return set(types)
    r = set()
    for x in e: r |= eval_expr(x, seen)
    return r

rev = None
def attrs_of(t):
    global rev
    if rev is None:
        rev = defaultdict(set)
        for a in attrsets:
            for m in expand(a):
                rev[m].add(a)
    return sorted(rev.get(t, set()))

def tgt_set(src, tgt):
    if tgt == 'self': return expand(src)
    return expand(tgt)

def matching(kind, s, t, cls=None):
    out = []
    for r in rules:
        if r[0] != kind: continue
        if cls and r[3] != cls: continue
        if s not in expand(r[1]): continue
        if t is not None:
            ts = expand(r[1]) if r[2] == 'self' else expand(r[2])
            if r[2] == 'self':
                if t != s: continue
            elif t not in ts: continue
        out.append(r)
    return out

def allowed(s, t, cls, perm):
    hits = [r for r in matching('allow', s, t, cls) if perm in r[4] or '*' in r[4]]
    return hits

AVC = re.compile(r'avc: +denied +\{ ([^}]*) \}.*?scontext=u:r:([^: ]+):s0\S* tcontext=u:(?:object_r|r):([^: ]+):s0\S* tclass=(\S+)')

def cmd_denials(path):
    seen = set()
    for line in open(path, encoding='utf-8', errors='replace'):
        m = AVC.search(line)
        if not m: continue
        perms, s, t, c = m.group(1).split(), m.group(2), m.group(3), m.group(4)
        for p in perms:
            key = (s, t, c, p)
            if key in seen: continue
            seen.add(key)
            st = 'ALLOWED-in-CIL?!' if allowed(s, t, c, p) else 'not allowed'
            da = [r for r in matching('dontaudit', s, t, c) if p in r[4]]
            print(f'{s:32} {t:28} {c:16} {p:12} {st}{"  (dontaudit!)" if da else ""}  srcknown={s in types} tgtknown={t in types}')

if __name__ == '__main__':
    a = sys.argv[1:]
    c = a[0]
    if c == 'allow':
        h = allowed(*a[1:5]); print('ALLOWED' if h else 'NOT allowed')
        for r in h: print('  ', r[0], r[1], r[2], r[3], ' '.join(sorted(r[4])), os.path.basename(r[5]))
    elif c in ('rules', 'dontaudit'):
        kind = 'allow' if c == 'rules' else 'dontaudit'
        t = a[2] if len(a) > 2 and a[2] != '-' else None
        cls = a[3] if len(a) > 3 else None
        for r in matching(kind, a[1], t, cls):
            print(r[0], r[1], r[2], r[3], ' '.join(sorted(r[4])), os.path.basename(r[5]))
    elif c == 'attrs':
        print(' '.join(attrs_of(a[1])))
    elif c == 'members':
        print(' '.join(sorted(expand(a[1]))))
    elif c == 'tt':
        for x in tts:
            if a[1] in expand(x[0]) if isinstance(x[0], str) else False:
                print(x)
    elif c == 'denials':
        cmd_denials(a[1])
    elif c == 'writable':
        # file types SRC can write (file class, write perm)
        out = set()
        for r in rules:
            if r[0] == 'allow' and r[3] == 'file' and ('write' in r[4] or '*' in r[4]) and a[1] in expand(r[1]):
                out |= ({a[1]} if r[2] == 'self' else expand(r[2]))
        print(' '.join(sorted(x for x in out if not x.endswith('_30_0'))))

def batch(lines):
    """Each line: SRC TGT CLASS PERM  -> prints ALLOWED/no"""
    for ln in lines:
        ln = ln.strip()
        if not ln or ln.startswith('#'): continue
        if ln.startswith('who '):
            # who TGT CLASS PERM : domains (concrete types) allowed
            _, t, c, p = ln.split()
            doms = set()
            for r in rules:
                if r[0] == 'allow' and r[3] == c and (p in r[4] or '*' in r[4]):
                    tset = expand(r[2]) if r[2] != 'self' else expand(r[1])
                    if t in tset:
                        doms |= expand(r[1])
            doms = sorted(d for d in doms if not d.endswith('_30_0'))
            print(f'WHO {t} {c} {p}: ' + ' '.join(doms))
            continue
        s, t, c, p = ln.split()
        print(f'{"ALLOWED" if allowed(s, t, c, p) else "no     "}  {s} {t} {c} {p}')

if __name__ == '__main__' and sys.argv[1] == 'batch':
    batch(sys.stdin)

# ---- validate a magiskpolicy rule file against the CIL (types/attrs/classes/perms) ----
def load_classes():
    classes = {}; commons = {}; cc = {}
    for f in FILES:
        p = os.path.join(ROOT, f)
        if not os.path.exists(p): continue
        for st in parse(tokenize(open(p).read())):
            if not isinstance(st, list) or not st: continue
            if st[0] == 'class' and len(st) == 3: classes[st[1]] = set(st[2])
            elif st[0] == 'common': commons[st[1]] = set(st[2])
            elif st[0] == 'classcommon': cc[st[1]] = st[2]
    for c, com in cc.items():
        classes.setdefault(c, set()).update(commons.get(com, set()))
    return classes

def items(tok):
    return tok

def validate(path):
    classes = load_classes()
    known = types | attrs | set(attrsets)
    declared = set()
    ok = True
    for n, raw in enumerate(open(path), 1):
        ln = raw.split('#')[0].strip()
        if not ln: continue
        toks = re.findall(r'\{|\}|[^\s{}]+', ln)
        # group sets
        grp = []; cur = None
        for t in toks:
            if t == '{': cur = []
            elif t == '}': grp.append(cur); cur = None
            elif cur is not None: cur.append(t)
            else: grp.append([t])
        kw = grp[0][0]
        def chk_t(lst):
            nonlocal ok
            for x in lst:
                if x not in known and x not in declared and x != '*':
                    print(f'{path}:{n}: unknown type/attr {x}'); ok = False
        if kw == 'type':
            declared.add(grp[1][0]); 
            if len(grp) > 2: chk_t(grp[2])
        elif kw == 'attribute':
            declared.add(grp[1][0])
        elif kw == 'typeattribute':
            chk_t(grp[1]); chk_t(grp[2])
        elif kw in ('allow', 'deny', 'dontaudit', 'auditallow'):
            if len(grp) != 5: print(f'{path}:{n}: wrong arity'); ok = False; continue
            chk_t(grp[1]); chk_t(grp[2])
            for c in grp[3]:
                if c not in classes: print(f'{path}:{n}: unknown class {c}'); ok = False; continue
                for p in grp[4]:
                    if p != '*' and p not in classes[c]:
                        print(f'{path}:{n}: class {c} has no perm {p}'); ok = False
        elif kw in ('permissive', 'enforce'):
            chk_t(grp[1])
        elif kw == 'genfscon':
            pass
        else:
            print(f'{path}:{n}: unknown statement {kw}'); ok = False
    print('VALID' if ok else 'ERRORS')

if __name__ == '__main__' and sys.argv[1] == 'validate':
    validate(sys.argv[2])
