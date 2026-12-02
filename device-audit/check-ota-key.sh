set -e
cd ~/ota-work
curl -fsSL "https://android.googlesource.com/platform/build/+/refs/heads/android11-release/target/product/security/testkey.x509.pem?format=TEXT" | base64 -d > aosp-testkey.x509.pem
echo "AOSP public testkey : $(openssl x509 -in aosp-testkey.x509.pem -noout -fingerprint -sha256 | cut -d= -f2)"
unzip -p <project>/ota/h716m-HY450-en-public-202502271129-202505231209.zip META-INF/com/android/otacert > otacert.pem
echo "update's otacert    : $(openssl x509 -in otacert.pem -noout -fingerprint -sha256 | cut -d= -f2)"
openssl x509 -in otacert.pem -noout -subject
mkdir -p otacerts && cd otacerts && rm -f * && unzip -q -o ~/ota-work/tree/old/system/system/etc/security/otacerts.zip
for c in *; do echo "device trusts ($c): $(openssl x509 -in $c -noout -fingerprint -sha256 | cut -d= -f2)"; done
