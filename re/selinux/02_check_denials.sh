#!/bin/bash
# Check every logged avc denial against the July CIL policy (unique tuples).
D=<project>/device-audit/research-20261202
Q="python3 <project>/re/selinux/cilq.py"
cat $D/avc-dmesg.txt $D/avc-logcat.txt > /tmp/avc-all.txt
$Q denials /tmp/avc-all.txt
