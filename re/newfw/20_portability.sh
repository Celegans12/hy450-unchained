#!/bin/bash
cd $HOME/fwdl/hy350max_20260113/work/tree/product_a/app
for a in tpjz_allwinner/tpjz_allwinner.apk MagcubicOS/MagcubicOS.apk; do
  echo "$a: $(aapt dump badging $a | grep -oE "(sdkVersion|targetSdkVersion):.[0-9]+" | tr '\n' ' ') $(aapt dump badging $a | grep native-code)"
  unzip -l $a | grep -oE 'lib/[^ ]+\.so' | head -8
done
