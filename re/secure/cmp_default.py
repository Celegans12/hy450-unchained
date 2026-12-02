# Compare the TA-verifying modulus in our OP-TEE with the public OP-TEE 3.7.0 default_ta.pem modulus prefix
import base64,hashlib
opt=open('../bootloader/work/items/boot_package_optee.bin','rb').read()
n=opt[0x3b2e6:0x3b2e6+256]
open('ta_pubkey_modulus.bin','wb').write(n)
pref=base64.b64decode('MIIEpAIBAAKCAQEAploYrcCzzuMMkCt9QJusu1pJiEIKseCSwIaR5p7voOHxL5D2Zt3qFVrAKLSd31IMbqXGGUOsaajyX/5gAKXSOswSAfNbugxRHCz0sHe51nI1HA9z')
assert pref[:12]==bytes.fromhex('308204a4020100028201010 0'.replace(' ',''))
dp=pref[12:]
print('device TA key: 2048-bit, located at optee+0x3b2e6, sha256(n)[:8]=',hashlib.sha256(n).hexdigest()[:16])
print('compare first %d modulus bytes with OP-TEE 3.7.0 default_ta.pem: match=%s'%(len(dp), n[:len(dp)]==dp))
print('device head',n[:4].hex(),' default head',dp[:4].hex())
print('preceding bytes',opt[0x3b2e6-8:0x3b2e6].hex(),' following',opt[0x3b2e6+256:0x3b2e6+264].hex())
