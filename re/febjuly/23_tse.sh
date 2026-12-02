cd ~/ota-work/tree
O=<project>/re/febjuly/out
A=old/vendor/etc/display/mips/database.TSE; B=july/vendor/etc/display/mips/database.TSE
xxd -l 64 $A; xxd -l 64 $B
python3 - $A $B <<'PY'
import sys
a=open(sys.argv[1],'rb').read(); b=open(sys.argv[2],'rb').read()
d=[i for i in range(len(a)) if a[i]!=b[i]]
print('diff bytes',len(d))
# ranges
r=[];s=d[0];p=d[0]
for i in d[1:]:
    if i-p>32: r.append((s,p)); s=i
    p=i
r.append((s,p))
print('ranges',len(r)); print([(hex(x),y-x+1) for x,y in r[:40]])
import re
for x,y in r[:40]:
    lo=max(0,x-64)
    names=re.findall(rb'[A-Za-z_][A-Za-z0-9_]{5,}',a[lo:x])
    print(hex(x), names[-1:] if names else '')
PY
echo == libtvpq strings diff
diff <(strings -n8 old/vendor/lib/libtvpq.so|sort -u) <(strings -n8 july/vendor/lib/libtvpq.so|sort -u)
echo == tvserver strings diff
diff <(strings -n8 old/vendor/bin/hw/tvserver|sort -u) <(strings -n8 july/vendor/bin/hw/tvserver|sort -u)
echo == libvideo strings diff
diff <(strings -n8 old/vendor/lib/libvideo.so|sort -u) <(strings -n8 july/vendor/lib/libvideo.so|sort -u)
