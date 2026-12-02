#!/bin/bash
# Repoint absolute symlinks of the unpacked JDK (/etc/..., /usr/...) into ~/tools/jdkroot.
R=~/tools/jdkroot
find $R -type l | while read l; do t=$(readlink "$l"); case "$t" in /*) [ -e "$R$t" ] && ln -sfn "$R$t" "$l";; esac; done
J=$R/usr/lib/jvm/java-25-openjdk-amd64
ls -la $J/conf/security/java.security && $J/bin/java -version 2>&1 | head -1
find $R -xtype l | head
