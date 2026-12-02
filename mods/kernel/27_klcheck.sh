T=~/ota-work/tree/july/vendor/usr/keylayout; W=$(mktemp -d); cd $W; unzip -q <project>/mods/hardening-module/HY450-Hardening-v1.3.zip
grep -nE "FACTORY|CLR_DATA|TEST|AGING" $T/customer_ir_fc00.kl
for f in system/vendor/usr/keylayout/*.kl; do
  b=$(basename $f)
  # every non-removed line must be byte-identical (ignoring CR) to the stock file
  diff <(tr -d '\r' < $T/$b | grep -vE "PRJ_(FACTORY_RESET|FACTORY_TEST|CLR_DATA|STRESS_TEST|PIC_TEST|TEST_)|FACAPI_CVTE_AGING|HISENSE_FAC_") <(grep -v '^# hy450:' $f) >/dev/null && echo "$b ok" || echo "$b DIFF"
done
grep -h '^# hy450' system/vendor/usr/keylayout/customer_ir_9088.kl
ls -la hy450fix.ko; sha256sum hy450fix.ko; rm -rf $W
