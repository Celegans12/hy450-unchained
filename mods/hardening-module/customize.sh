# Magisk module installer hook: set safe permissions (no setuid anywhere).
set_perm_recursive $MODPATH 0 0 0755 0644
for f in wifi qw systemmixservice hotel_server.sh replace_file.sh; do set_perm $MODPATH/system/bin/$f 0 2000 0755; done
set_perm $MODPATH/system/vendor/bin/dbgserver 0 2000 0755
set_perm $MODPATH/post-fs-data.sh 0 0 0755
set_perm $MODPATH/service.sh 0 0 0755
for k in hy450fix.ko mali_kbase_r38.ko; do [ -f $MODPATH/$k ] && set_perm $MODPATH/$k 0 0 0600; done
CFG=/data/adb/hy450
mkdir -p $CFG; chmod 0700 $CFG
cat > $CFG/README <<'R'
HY450 hardening v1.3 options: create an (empty) file with the name to switch it on, delete it to
switch off, then reboot.
  casting_remote  keep toofifi LAN remote control open (phone remote / mirroring app)
  adb_lan_off     firewall network ADB (tcp 5555)
  no_thermal      keep the stock 105 C throttle point (default 90 C)
  cpu_cap         CPU cap in kHz as file content, e.g. 1320000 (default none)
  no_ss_cool      keep full CPU speed while the screen-off screensaver runs (default: 672 MHz,
                  because the fan is off then)
  lock_nodes      restrict the physical-memory devices (test picture/video/sound after)
  hy450fix        load the hot-fix kernel module (hy450fix.limits: lines for /proc/hy450fix)
  privacy         location, background scans and assist capture off
  oem_ro          mount /oem read-only at boot (stops planted root services; gravity
                  calibration in MagcubicOS may then fail to save)
  mali_r38        patched GPU driver r38p2 (file content = GPU MHz, empty = 700 as stock). Falls back to
                  stock automatically after 2 boots that don't complete.
R
chmod 0600 $CFG/README
ui_print "- HY450 hardening v1.3 installed. Options: $CFG/README. Reboot to activate."
