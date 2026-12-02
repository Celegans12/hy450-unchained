#!/usr/bin/env python3
# Summarise the CPU OPP table of the stock DT: per opp, freq and voltage per prop name.
import re, os
t = open(os.path.expanduser('~/ota-work/dt/sunxi.dts')).read()
m = re.search(r'cpu-opp-table \{(.*?)\n\t\};', t, re.S)
body = m.group(1)
names = {}
for om in re.finditer(r'opp@(\d+) \{(.*?)\};', body, re.S):
    hz = int(om.group(1)) // 1000000
    row = {}
    for pm in re.finditer(r'(opp-microvolt[-\w]*|opp-supported-hw|opp-hz) = <([^>]*)>;', om.group(2)):
        if pm.group(1) == 'opp-hz':
            continue
        row[pm.group(1)] = pm.group(2)
    vals = {}
    for k, v in row.items():
        vals.setdefault(v, []).append(k.replace('opp-microvolt', 'mv') or 'mv')
    print(hz, 'MHz:', '; '.join('%s uV <- %s' % (int(v.split()[0], 16) if v.startswith('0x') else v, ','.join(k)) for v, k in vals.items()))
