#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F2=vendor/aw/homlet/tvsystem/tvserver/V1_0/ITvServer.java
awk '/public [A-Za-z<>]+ [A-Za-z0-9_]+\(.*\) throws RemoteException \{/{match($0,/ [A-Za-z0-9_]+\(/); m=substr($0,RSTART+1,RLENGTH-2)} /mRemote.transact\(/{match($0,/transact\([0-9]+/); c=substr($0,RSTART+9,RLENGTH-9); if(m!=""){print c, m; m=""}}' $F2 | grep -E "WB|Gamma|VideoRange|CEC(Standby|SendMessage|SetWakeup|EnableFunction|SetPowerStatus)|PowerMode|PQValue|EnableScreenCover|DisableScreenCover|userSetScene|getArcPort|HDMIGetPortStatus|GetSourceSignalInfo|getTvSourceSignalInfo|TimerMode|TimerList" | sort -n
