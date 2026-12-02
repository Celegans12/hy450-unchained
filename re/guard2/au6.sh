#!/bin/bash
A=~/ota-work/tree/july/vendor/lib/hw/audio.primary.ares.so
strings -n 3 -t x $A | awk '$2 ~ /^[a-z][a-z0-9_]+$/' | awk '{printf "%s ", $2} END{print ""}'
ls /opt 2>/dev/null; which ghidra analyzeHeadless 2>/dev/null; ls ~ | head -30
