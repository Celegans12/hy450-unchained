import sys
src=open('or1k_mini.py').read().split('for s in sys.argv')[0]
f,a,b=sys.argv[1],int(sys.argv[2],16),int(sys.argv[3],16)
sys.argv=['x',f]; exec(src)
for p in range(a,b,4): print('%05x: %s'%(p,dis(p)))
