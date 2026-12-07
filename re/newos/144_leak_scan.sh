#!/bin/bash
# Leak scan of the public repo tree before anything is published.
R=<project>/hy450-open
cd $R
echo "== private keys / key files";  grep -rlIE --exclude-dir=.git 'BEGIN [A-Z ]*PRIVATE KEY' . ; find . -iname '*.pk8' -o -iname '*.jks' -o -iname '*.keystore' -o -iname '*.p12'
echo "== personal identifiers";      grep -rnIiE --exclude-dir=.git 'user|uyar|HYTY[0-9]{6,}|omeruyar' . | head
echo "== MAC-like (6 octets)";       grep -rnoIE --exclude-dir=.git '(^|[^0-9A-Fa-f:])([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}([^0-9A-Fa-f:]|$)' . | grep -v 'xx:xx' | head
echo "== private LAN IPs";           grep -rnoIE --exclude-dir=.git '\b(192\.168|10\.[0-9]+|172\.(1[6-9]|2[0-9]|3[01]))\.[0-9]+\.[0-9]+\b' . | head
echo "== secure storage / HDCP dumps"; grep -rlIiE --exclude-dir=.git 'hdcpkey.{0,4}[0-9a-f]{32}' . | head
echo "== Wi-Fi credentials (filled-in PSK= lines; templates use <...>)"; grep -rnIE --exclude-dir=.git 'PSK=[^<$"[:space:]]' . | head
echo "== binaries";                  find . -path ./.git -prune -o -type f ! -name '*.md' ! -name '*.sh' ! -name '*.ps1' ! -name '*.py' ! -name '*.java' ! -name '*.c' ! -name '*.h' ! -name '*.xml' ! -name '*.patch' ! -name '*.dts' ! -name '*.ini' ! -name '*.prop' ! -name '*.rc' ! -name '*.its' ! -name '*.env' ! -name '*.config' ! -name 'Kbuild' ! -name 'SHA256SUMS' ! -name '*.txt' ! -name 'LICENSE*' ! -name '.gitignore' ! -name '*.draft' -print0 | xargs -0 -r file | grep -v ' text' | head -20
echo "== largest files";             find . -path ./.git -prune -o -type f -printf '%s %p\n' | sort -rn | head -8
echo "== counts";                    find . -path ./.git -prune -o -type f | wc -l; du -sh .
