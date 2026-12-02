#!/bin/bash
# Print key snippets of vendor changes in AOSP classes
S=~/ota-work/julyx/fwjadx/services/sources/com/android/server
F=~/ota-work/julyx/fwjadx/framework/sources
sn(){ echo "=================== $1 :$2-$3"; sed -n "$2,$3p" $1 | cut -c1-300; }
sn $S/am/ActivityManagerService.java 16030 16050
grep -n "AwTvSourceManager" $S/am/ActivityManagerService.java | head
sn $S/pm/permission/PermissionManagerService.java 2300 2325
sn $S/pm/permission/PermissionManagerService.java 2655 2670
sn $S/pm/permission/PermissionManagerService.java 2975 2990
sn $S/uri/UriGrantsManagerService.java 785 815
sn $S/am/BroadcastQueue.java 560 572
sn $S/wm/ActivityStarter.java 1040 1065
sn $S/wm/ActivityStartController.java 115 140
sn $F/android/os/PrjScreen.java 1 185
sn $F/android/app/ResourcesManager.java 380 410
