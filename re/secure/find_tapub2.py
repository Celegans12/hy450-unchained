# Broader search: any byte offset, BE/LE, and 32-bit-word-reversed arrays
import sys,hashlib
opt=open(sys.argv[1],'rb').read(); ta=open(sys.argv[2],'rb').read()
h=ta[20:52]; sig=int.from_bytes(ta[52:308],'big')
di=bytes.fromhex('3031300d060960864801650304020105000420')+h
want=int.from_bytes(b'\x00\x01'+b'\xff'*(256-3-len(di))+b'\x00'+di,'big')
hits=0
for off in range(0,len(opt)-256):
    blk=opt[off:off+256]
    cands=[int.from_bytes(blk,'big'),int.from_bytes(blk,'little')]
    if off%4==0:
        w=[blk[i:i+4] for i in range(0,256,4)]
        cands.append(int.from_bytes(b''.join(x for x in reversed(w)),'big'))
    for n in cands:
        if n.bit_length()==2048 and n&1 and pow(sig,65537,n)==want:
            print('hit at 0x%x'%off); hits+=1
print('hits',hits)
# also: where is 0x010001 exponent stored
import re
print('e=65537 BE offsets', [hex(m.start()) for m in re.finditer(b'\x00\x01\x00\x01',opt)][:10])
