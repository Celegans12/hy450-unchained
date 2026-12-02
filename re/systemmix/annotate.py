import subprocess, re, sys
lib, dis, pltbase = sys.argv[1], sys.argv[2], int(sys.argv[3], 16)
out = subprocess.run(['arm-linux-gnueabi-readelf', '-W', '-r', lib], capture_output=True, text=True).stdout
sec = out.split("'.rel.plt'")[1]
names = []
for l in sec.splitlines():
    m = re.match(r'\s*[0-9a-f]+\s+[0-9a-f]+\s+R_ARM_JUMP_SLOT\s+[0-9a-f]+\s+(\S+)', l)
    if m: names.append(m.group(1))
pm = {}
for i, n in enumerate(names):
    pm[pltbase + 32 + 16 * i] = n
d = subprocess.run(['arm-linux-gnueabi-c++filt'], input='\n'.join(names), capture_output=True, text=True).stdout.split('\n')
pm = {a: d[i] for i, a in enumerate(sorted(pm))}
src = open(dis).read().splitlines()
res = []
for l in src:
    m = re.search(r'\b(bl|blx|b\.w|b)\s+([0-9a-f]+)\b', l)
    if m and int(m.group(2), 16) in pm:
        l += '   ; ' + pm[int(m.group(2), 16)]
    res.append(l)
open(dis + '.ann', 'w').write('\n'.join(res))
print(len(names), 'plt entries')
