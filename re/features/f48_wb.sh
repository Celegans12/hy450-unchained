#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F2=vendor/aw/homlet/tvsystem/tvserver/V1_0/ITvServer.java
grep -n -E "(factorySetWBValue|factorySetWBValueNotSave|factoryColorTempNotSaveValueWriteIni|factoryGetWBValue|setGammaRGBValue|factoryCopyWBInfo|factoryResetWBInfo|factoryGetWBData|setVideoRange|userSetScene|factorySetPQValue|factoryAdvanceSetColorManager)\(" $F2 | head -20
grep -n -E "static final int (factorySetWBValue|factorySetWBValueNotSave|setGammaRGBValue|setVideoRange|factoryColorTempNotSaveValueWriteIni|factoryGetWBValue|SubDeviceCECStandbyDevice|SubDeviceCECSendMessage|factorySetPowerMode|factoryGetPowerMode|SubDeviceCECSetWakeupEnable)" $F2
grep -n -E "transact\([0-9]+" $F2 | head -3
grep -n -B1 -A3 "public int factorySetWBValueNotSave" $F2 | head; grep -n -A12 "public int factorySetWBValueNotSave(" $F2 | grep -E "transact" 
