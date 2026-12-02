T=~/ota-work/tree/new; K=<project>/mods/keys
echo "== update_engine payload verification key"
for f in $T/system/system/etc/update_engine/update-payload-key.pub.pem; do ls -l $f 2>&1; done
if [ -f $T/system/system/etc/update_engine/update-payload-key.pub.pem ]; then
  openssl rsa -pubin -in $T/system/system/etc/update_engine/update-payload-key.pub.pem -noout -modulus 2>/dev/null | sha256sum
  openssl x509 -in $K/testkey.x509.pem -noout -modulus | sha256sum | sed 's/$/  (AOSP testkey)/'
fi
echo "== otacerts"; unzip -l $T/system/system/etc/security/otacerts.zip | tail -n +4 | head -3
echo "== Virtual A/B & update props"
grep -hE 'virtual_ab|ab_update|dynamic_partitions|ro.build.ab_update|ro.boot.dynamic|ota.' $T/vendor/build.prop $T/system/system/build.prop $T/product/build.prop 2>/dev/null | sort -u
echo "== update_engine binaries"
ls -l $T/system/system/bin/update_engine* $T/system/system/bin/update_verifier 2>&1
echo "== AVB: vbmeta public keys vs AOSP test keys"
mkdir -p ~/ota-tools/avb && cd ~/ota-tools/avb
for k in testkey_rsa2048.pem testkey_rsa4096.pem; do
  [ -s $k ] || curl -fsSL "https://android.googlesource.com/platform/external/avb/+/refs/heads/android11-release/test/data/$k?format=TEXT" | base64 -d > $k
done
[ -s avbtool.py ] || curl -fsSL "https://android.googlesource.com/platform/external/avb/+/refs/heads/android11-release/avbtool.py?format=TEXT" | base64 -d > avbtool.py
for k in testkey_rsa2048.pem testkey_rsa4096.pem; do python3 avbtool.py extract_public_key --key $k --output ${k%.pem}.avbpubkey; echo "$k pubkey sha1: $(sha1sum < ${k%.pem}.avbpubkey | cut -c1-40)"; done
for v in vbmeta vbmeta_system vbmeta_vendor; do
  python3 avbtool.py info_image --image ~/ota-work/new/$v.img 2>/dev/null | grep -E 'Algorithm|Public key \(sha1\)|Flags|Rollback Index:' | sed "s/^/$v: /"
done
echo "== vendor OTA: postinstall flags per partition"
python3 - <<'PY'
import zipfile, struct
p = zipfile.ZipFile('<project>/ota/h716m-HY450-en-public-202502271129-202505231209.zip').open('payload.bin').read()
def varint(b,i):
    r=s=0
    while True:
        c=b[i];i+=1;r|=(c&0x7f)<<s;s+=7
        if c<0x80:return r,i
def fields(b):
    i=0;o=[]
    while i<len(b):
        k,i=varint(b,i);f,t=k>>3,k&7
        if t==0:v,i=varint(b,i)
        elif t==1:v=b[i:i+8];i+=8
        elif t==5:v=b[i:i+4];i+=4
        else:
            n,i=varint(b,i);v=b[i:i+n];i+=n
        o.append((f,t,v))
    return o
_,_,ms,_=struct.unpack('>4sQQI',p[:24])
for f,t,v in fields(p[24:24+ms]):
    if f==13:
        d={}
        for a,_,x in fields(v): d.setdefault(a,x)
        info={k:d[k] for k in (2,3,4,9) if k in d}
        print(d[1].decode(), {k:(x.decode() if isinstance(x,bytes) else x) for k,x in info.items()})
    elif f in (12,14,15,16,17,18): print('manifest field',f, v if not isinstance(v,bytes) else v[:80])
PY
