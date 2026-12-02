#!/bin/bash
G=~/tools/ghidra_new/ghidra_12.2_PUBLIC
grep -i java $G/Ghidra/application.properties
J=~/tools/jdkroot/usr/lib/jvm/java-21-openjdk-amd64
ls $J; cat $J/release 2>&1 | head -3
