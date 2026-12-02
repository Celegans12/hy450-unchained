# Find the RSA modulus embedded in OP-TEE that verifies the TA signatures (prints only length + head/tail bytes)
import sys,hashlib
opt=open(sys.argv[1],'rb').read()
ta=open(sys.argv[2],'rb').read()
hs=32; ss=256
h=ta[20:52]; sig=int.from_bytes(ta[52:52+ss],'big')
di=bytes.fromhex('3031300d060960864801650304020105000420')+h
want=b'\x00\x01'+b'\xff'*(256-3-len(di))+b'\x00'+di
found=[]
for off in range(0,len(opt)-256,4):
    blk=opt[off:off+256]
    for endian in ('big','little'):
        n=int.from_bytes(blk,endian)
        if n.bit_length()!=2048 or n%2==0: continue
        if pow(sig,65537,n)==int.from_bytes(want,'big'):
            found.append((off,endian,n))
for off,e,n in found:
    nb=n.to_bytes(256,'big')
    print('modulus found at optee offset 0x%x (%s-endian), 2048 bits, head %s.. tail ..%s sha256(n)=%s'%(off,e,nb[:4].hex(),nb[-4:].hex(),hashlib.sha256(nb).hexdigest()[:16]))
    open(sys.argv[3],'wb').write(nb)
if not found: print('no modulus verifies the TA signature')
