set -e
cd ~/ota-work
curl -fsSL "https://android.googlesource.com/platform/build/+/refs/heads/android11-release/target/product/security/platform.x509.pem?format=TEXT" | base64 -d > aosp-platform.x509.pem
echo "AOSP test platform key: $(openssl x509 -in aosp-platform.x509.pem -noout -fingerprint -sha256 | cut -d= -f2)"
for apk in tree/new/product/app/SpectraOS/SpectraOS.apk tree/new/product/app/StoreOs_QZ/StoreOs_QZ.apk tree/new/system/system/system_ext/priv-app/Settings/Settings.apk tree/new/system/system/framework/framework-res.apk; do
  cert=$(unzip -l $apk | awk '/META-INF\/.*\.(RSA|DSA|EC)$/ {print $4; exit}')
  if [ -n "$cert" ]; then
    fp=$(unzip -p $apk "$cert" | openssl pkcs7 -inform DER -print_certs 2>/dev/null | openssl x509 -noout -fingerprint -sha256 | cut -d= -f2)
  else
    fp="(v2/v3-only signature; checking signing block)"
    python3 - "$apk" <<'PY'
import sys,hashlib,struct
b=open(sys.argv[1],'rb').read(); i=b.rfind(b'APK Sig Block 42')
blk=b[max(0,i-200000):i]
# find DER certificates (0x30 0x82 len) and hash candidates
import re
for m in re.finditer(rb'\x30\x82(..)\x30\x82', blk, re.S):
    n=struct.unpack('>H',m.group(1))[0]+4; c=blk[m.start():m.start()+n]
    print('   cert sha256', ':'.join('%02X'%x for x in hashlib.sha256(c).digest())); break
PY
  fi
  echo "$(basename $apk): $fp"
done
