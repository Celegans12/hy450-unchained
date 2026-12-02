#!/bin/bash
W=~/build/h713/.ukv
for a in h616-r20p0:305745 h616-r20p0:632992 aml-r44p0:746647 rk-g15p0:5020853; do
  f=${a%%:*}; n=${a##*:}; echo "#### $f L$n"
  sed -n "$((n-30)),$((n+4))p" $W/$f.dis | cut -c1-100
done
