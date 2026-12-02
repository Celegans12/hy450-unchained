import struct,sys,re
B=open('~/ota-work/vendorlibs/lib/egl/libGLES_mali.so','rb').read()
TS,TE,DELTA=0x284460,0x284460+0x90fe38,0x1000
targets=[int(x,16) for x in sys.argv[1:]]
def hw(a): o=a-DELTA; return struct.unpack('<H',B[o:o+2])[0]
for P in range(TS&~3,TE,4):
    o=P-DELTA; w=struct.unpack('<I',B[o:o+4])[0]
    for t in targets:
        A=(t-4-w)&0xffffffff
        if -200<=P-A<=4200 and TS<=A<TE and A%2==0:
            h=hw(A)
            if (h&0xff78)==0x4478:  # add rd, pc
                print('lit@%x add-pc@%x -> %x'%(P,A,t))
