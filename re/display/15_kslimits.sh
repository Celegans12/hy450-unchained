#!/bin/bash
N=~/ota-work/jadx/new
grep -rlE 'persist\.sys\.keystone\.(lt|rb)|keystone_lt|CorrectionActivity' $N --include=*.java | head -20
echo ===
for f in $(grep -rlE 'persist\.sys\.keystone\.(lt|rb)' $N --include=*.java | head -6); do echo "## $f"; grep -nE 'MAX|max|limit|LIMIT|300|500|[^0-9](150|200|240|250|400|480)[^0-9]' $f | head -25; done
