#!/bin/bash
# raspberry-vanilla android-17.0, shallow (README step 3, "reduce download size" variant). Init only.
set -e
export PATH=$HOME/bin:$PATH
A=~/aosp17; mkdir -p $A; cd $A
if [ ! -d .repo/manifests ]; then
  repo init -u https://android.googlesource.com/platform/manifest -b android-17.0.0_r1 --depth=1 </dev/null 2>&1 | tail -5
fi
RV=https://raw.githubusercontent.com/raspberry-vanilla/android_local_manifest/android-17.0
mkdir -p .repo/local_manifests
curl -fsSL -o .repo/local_manifests/manifest_brcm_rpi.xml $RV/manifest_brcm_rpi.xml
curl -fsSL -o .repo/local_manifests/remove_projects.xml $RV/remove_projects.xml
ls -la .repo/local_manifests
echo "projects in manifest: $(repo list -n 2>/dev/null | wc -l)"
grep -c '<remove-project' .repo/local_manifests/remove_projects.xml | sed 's/^/removed projects: /'
