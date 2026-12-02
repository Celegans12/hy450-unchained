#!/bin/bash
JN=$HOME/fwdl/hy350max_20260113/work/jadx/HanYingH713TVApp_HY/sources
JL=$HOME/ota-work/casting/jadx/HanYingH713TVApp_HY/sources
for f in c/c/e/d/Cif.java c/c/e/e/Cfor.java com/android/toofifi/base/Cdo.java; do echo "==== diff $f"; diff -w $JL/$f $JN/$f | grep -vE '^[<>] *(//|$)' | head -40; done
echo "==== TLS trust in Jan toofifi"; grep -rnlE 'X509TrustManager|HostnameVerifier|ALLOW_ALL|checkServerTrusted' $JN --include=*.java | grep -vE 'okhttp3|androidx|exoplayer' | head
for f in $(grep -rnlE 'checkServerTrusted' $JN --include=*.java | grep -vE 'okhttp3|androidx|exoplayer' | head -3); do echo "-- $f"; grep -nA3 'checkServerTrusted' $f | head -12; done
echo "==== updater install path in Jan Cdo"; grep -nE 'md5|MD5|PackageInstaller|install|HttpURLConnection|HttpsURLConnection|setHostnameVerifier|SSLSocketFactory' $JN/com/android/toofifi/base/Cdo.java | head -20
