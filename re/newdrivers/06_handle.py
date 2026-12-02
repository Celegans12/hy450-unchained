# Find private_handle_t check in libGLES_mali (cmp version/numInts/numFds) and magic literal in gralloc libs.
import re,sys,glob,os
H=os.path.expanduser('~')
roots={'ours':H+'/ota-work/tree/july/vendor','h726jan':H+'/fwdl/hy350max_20260113/work/tree/vendor_a','h726apr':H+'/fwdl/hy450max_mf/work/tree/vendor_a'}
pat=re.compile(rb'(.)\x28.\xd1\xa8\x68(.)\x28\x04\xbf\x68\x68(.)\x28',re.S)
for k,r in roots.items():
    d=open(r+'/lib/egl/libGLES_mali.so','rb').read()
    ms=[(hex(m.start()),m.group(1)[0],m.group(2)[0],m.group(3)[0]) for m in pat.finditer(d)]
    print(k,'libGLES handle checks (off, version, numInts, numFds):',ms)
    print(k,'libGLES magic literal count:',d.count(bytes.fromhex('92151403')))
    for g in glob.glob(r+'/lib/hw/gralloc.*.so')+glob.glob(r+'/lib/*gralloc*.so')+glob.glob(r+'/lib/hw/android.hardware.graphics.*.so'):
        b=open(g,'rb').read()
        print('  ',os.path.basename(g),'magic literal count',b.count(bytes.fromhex('92151403')),'movw#0x1592', len(re.findall(rb'\x41\xf2\x92\x50|\x41\xf2\x92\x51|\x41\xf2\x92\x52|\x41\xf2\x92\x53',b)))
