#!/bin/bash
cd ~/ota-work/julyx/fwjadx; S=services/sources/com/android/server
sed -n 1450,1485p $S/am/ProcessRecord.java; echo ====; sed -n 1772,1783p $S/am/ProcessList.java; echo ===
sed -n 4556,4575p $S/policy/PhoneWindowManager.java; echo ===; sed -n 4882,4895p $S/am/ActivityManagerService.java
