"""Entry-level diff: stock 0523 ramdisk vs Magisk July ramdisk (after removing Magisk additions)."""
import subprocess
s = open('<project>/mods/firmware/unmagisk_boot.py').read()
ns = {}; exec(s[s.index('def parse'):s.index('ents = parse(cpio)')], ns)
a = {e['name']: e for e in ns['parse'](open('ramdisk0523.cpio', 'rb').read())}
b = {e['name']: e for e in ns['parse'](open('ramdisk.cpio', 'rb').read())}
print('only in 0523:', sorted(set(a) - set(b))[:20])
print('only in July-magisk:', sorted(set(b) - set(a))[:20])
same = diffdata = 0
for n in sorted(set(a) & set(b)):
    x, y = a[n], b[n]
    if x['mode'] != y['mode'] or x['uid'] != y['uid'] or x['gid'] != y['gid']:
        print('META', n, oct(x['mode']), oct(y['mode']), x['uid'], y['uid'])
    if x['data'] != y['data']: diffdata += 1; print('DATA', n, len(x['data']), len(y['data']))
    else: same += 1
print('same data:', same, 'different data:', diffdata)
print('init 0523:', oct(a['init']['mode']), a['init']['data'][:40])
print('.backup/init July:', oct(b['.backup/init']['mode']), b['.backup/init']['data'][:40])
print('.backup/.magisk:', b['.backup/.magisk']['data'].replace(b'\n', b' ')[:200])
