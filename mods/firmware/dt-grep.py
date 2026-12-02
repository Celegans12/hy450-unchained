"""Print the DT nodes relevant to cooling/projection from the decompiled July DTS."""
import re, sys, os
p = os.path.expanduser('~/ota-work/dt/sunxi.dts')
s = open(p).read()
def node(name_re, maxlen=1800):
    out = []
    for m in re.finditer(r'^(\t*)([\w@,.-]*(?:' + name_re + r')[\w@,.-]*)\s*\{', s, re.M | re.I):
        ind = m.group(1); start = m.start()
        end = s.find('\n' + ind + '};', start)
        out.append(s[start:end + len(ind) + 3][:maxlen])
    return out
for pat in ('fan', 'thermal-zones', 'cpu_thermal', 'ntc', 'motor', 'prj', 'keystone', 'gsensor|sc7a20|accel', 'tof|vl53|laser', 'camera|csi', 'panel|lcd0|tvdisp', 'ir_rx|s_cir|irrx', 'cpu-opp|opp-table|cpu_opp'):
    ns = node(pat)
    print(f'\n######## {pat}: {len(ns)} node(s)')
    for n in ns[:4]:
        print(n); print('----')
# phandle -> label map for gpio references
print('\n######## pio / r_pio phandles')
for lab in ('pio', 'r_pio'):
    m = re.search(r'^\t*(' + lab + r'): pinctrl@[0-9a-f]+ \{', s, re.M)
    print(lab, 'found' if m else 'not labelled')
