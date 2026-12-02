#!/bin/bash
W=~/ota-work/vapps; J=~/ota-tools/jadx/bin/jadx
for d in MagcubicOS tpjz_allwinner CloseDialog_QZ HYK_TEST AwSource VideoInputService AwManager AwLiveTv TvdVideo ExpandSDK ScreenSaverQZ ClearMemory HTC_Wizard_QZ PackageOverride AwTvProvision Settings; do
  [ -d $W/jadx/$d/sources ] && continue
  $J -q -j 4 --no-res -d $W/jadx/$d $W/apk/$d/$d.apk >/dev/null 2>&1; echo "done $d"
done
