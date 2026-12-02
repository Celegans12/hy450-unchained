#!/bin/bash
# No sudo: fetch Ubuntu's openjdk-21 JDK debs and unpack into ~/tools/jdkroot, then merge with the installed JRE.
set -e
mkdir -p ~/tools/jdkdl25 ~/tools/jdkroot && cd ~/tools/jdkdl25
apt-get download openjdk-25-jdk-headless openjdk-25-jre-headless 2>&1 | tail -2
for d in *.deb; do dpkg -x "$d" ~/tools/jdkroot; done
J=~/tools/jdkroot/usr/lib/jvm/java-25-openjdk-amd64
ls $J/bin | grep -E "^javac$|^java$"
$J/bin/javac -version
