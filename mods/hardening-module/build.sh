# Builds the HY450 hardening Magisk module zip.
# - Generates OUR OTA signing key once (mods/keys/hy450-ota.*); KEEP THE PRIVATE KEY SAFE & SECRET.
# - Puts only our certificate into system/etc/security/otacerts.zip (replaces the public AOSP testkey).
# - Hides the vendor dropper/updater/telemetry apps from /product via Magisk ".replace" dirs.
set -e
S=<project>/mods/hardening-module
K=<project>/mods/keys
W=$(mktemp -d); M=$W/module
if [ ! -s $K/hy450-ota.pk8 ]; then
  openssl genrsa -out $W/k.pem 4096 2>/dev/null
  openssl req -new -x509 -key $W/k.pem -out $K/hy450-ota.x509.pem -days 10950 -sha256 \
    -subj "/CN=HY450 OTA (private)/O=projector mods"
  openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt -in $W/k.pem -out $K/hy450-ota.pk8
  echo "generated NEW OTA key"
fi
echo "our OTA cert: $(openssl x509 -in $K/hy450-ota.x509.pem -noout -fingerprint -sha256 | cut -d= -f2)"
mkdir -p $M && cp -r $S/module.prop $S/post-fs-data.sh $S/service.sh $S/customize.sh $S/system $S/META-INF $M/
find $M -type f \( -name '*.sh' -o -name '*.prop' -o -name 'hosts' -o -name wifi -o -name qw -o -name systemmixservice -o -name dbgserver -o -name '*.ini' -o -name '*.kl' -o -name 'update*' \) -exec sed -i 's/\r$//' {} +
mkdir -p $M/system/etc/security
(cd $W && cp $K/hy450-ota.x509.pem hy450-ota.x509.pem && python3 -c "
import zipfile; z=zipfile.ZipFile('$M/system/etc/security/otacerts.zip','w',zipfile.ZIP_STORED); z.write('hy450-ota.x509.pem'); z.close()")
# v1.3: hot-fix kernel module (loaded only if /data/adb/hy450/hy450fix exists)
cp <project>/mods/kernel/out/hy450fix.ko $M/hy450fix.ko
# v1.3: patched Mali r38p2 (only used if /data/adb/hy450/mali_r38 exists)
[ -f <project>/mods/kernel/out/mali_kbase_r38.ko ] && cp <project>/mods/kernel/out/mali_kbase_r38.ko $M/mali_kbase_r38.ko
# v1.3: factory-remote / factory-test keys commented out of the vendor keylayouts
KL=~/ota-work/tree/july/vendor/usr/keylayout
mkdir -p $M/system/vendor/usr/keylayout
for f in customer_ir_3412 customer_ir_9088 customer_ir_fc00 sunxi-ir-uinput sunxi-ir-vendor sunxi-ir; do
  sed -E 's/^([[:space:]]*key[[:space:]]+[0-9]+[[:space:]]+(PRJ_(FACTORY_RESET|FACTORY_TEST|CLR_DATA|STRESS_TEST|PIC_TEST|TEST_[A-Z_]+)|FACAPI_CVTE_AGING|HISENSE_FAC_[A-Z_]+)([[:space:]].*)?)$/# hy450: \1/' $KL/$f.kl > $M/system/vendor/usr/keylayout/$f.kl
  echo "$f.kl: $(grep -c '^# hy450:' $M/system/vendor/usr/keylayout/$f.kl) keys removed"
done
for app in StoreOs_QZ HtcOtaUpdate_QZ UpdateService_L010 ExpandSDK EventUploadService; do
  mkdir -p $M/system/product/app/$app && touch $M/system/product/app/$app/.replace
done
chmod 755 $M/system/bin/wifi $M/system/bin/qw $M/system/bin/hotel_server.sh $M/system/bin/replace_file.sh $M/system/bin/systemmixservice $M/system/vendor/bin/dbgserver $M/*.sh $M/META-INF/com/google/android/update-binary
OUT=<project>/mods/hardening-module/HY450-Hardening-$(sed -n 's/^version=//p' $S/module.prop | tr -d '\r').zip
rm -f $OUT; (cd $M && zip -q -r -X $OUT .)
unzip -l $OUT | awk 'NR>3 && $4!="" {print $4}' | head -40
sha256sum $OUT
rm -rf $W
