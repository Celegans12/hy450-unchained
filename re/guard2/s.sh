#!/bin/bash
# usage: s.sh file start end [start end ...]
f="$1"; shift
while [ $# -ge 2 ]; do echo "===== $f:$1-$2"; sed -n "$1,$2p" "$f" | cut -c1-400; shift 2; done
