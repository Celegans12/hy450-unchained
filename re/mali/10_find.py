import re,struct,sys
B=open('~/ota-work/vendorlibs/lib/egl/libGLES_mali.so','rb').read()
for p in sys.argv[1:]:
    o=B.find(p.encode()); print(p, hex(o) if o>=0 else None)
