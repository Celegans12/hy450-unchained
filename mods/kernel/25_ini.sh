T=~/ota-work/tree/july/system/system/etc
for f in porvider_whitelist grant_permission_apps allow_skip_permissions_review unknow_source_whitelist; do echo "== $f"; cat $T/$f.ini; echo; done
