cd ~/ota-tools/avb
B="https://android.googlesource.com/platform/external/avb/+/refs/heads/android12-release"
curl -fsSL "$B/avbtool.py?format=TEXT" | base64 -d > avbtool.py
head -3 avbtool.py
for k in testkey_rsa2048.pem testkey_rsa4096.pem; do python3 avbtool.py extract_public_key --key $k --output ${k%.pem}.avbpubkey && echo "$k pubkey sha1: $(sha1sum < ${k%.pem}.avbpubkey | cut -c1-40)"; done
for v in vbmeta vbmeta_system vbmeta_vendor; do
  echo "== $v"; python3 avbtool.py info_image --image ~/ota-work/new/$v.img 2>&1 | grep -E 'Algorithm|Public key \(sha1\)|^Flags|Rollback Index:|Partition Name|Chain' | head -8
done
