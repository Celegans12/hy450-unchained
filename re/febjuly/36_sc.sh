grep -n 'autoKeystone\|initAngle\|sourceList\|brandLogo\|grayBorder\|manualKeystone' ~/ota-work/febjuly/oem/shortcuts.config | tr -d '\r'
strings ~/ota-work/tree/july/system/system/framework/services.jar 2>/dev/null | grep -c shortcuts.config
grep -rl 'shortcuts.config' ~/ota-work/julyx/fwjadx/services/sources 2>/dev/null | head -3
grep -rh '"/oem/shortcuts.config"\|"/system/shortcuts.config"' ~/ota-work/julyx/fwjadx/services/sources ~/ota-work/julyx/fwjadx/framework/sources 2>/dev/null | head -5
