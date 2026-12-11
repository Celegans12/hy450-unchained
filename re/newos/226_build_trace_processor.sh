#!/bin/bash
# Build the host trace_processor_shell from our AOSP tree (performance analysis of perfetto traces, 2026-12-11).
cd ~/aosp17 && source build/envsetup.sh >/dev/null 2>&1 && lunch aosp_hy450_tv_mali-cp2a-userdebug >/dev/null 2>&1 || { echo "lunch failed"; exit 1; }
m -j10 trace_processor_shell 2>&1 | tail -5
ls -la out/host/linux-x86/bin/trace_processor_shell
