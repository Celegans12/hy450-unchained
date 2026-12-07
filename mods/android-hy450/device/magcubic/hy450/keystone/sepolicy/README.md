# Keystone SELinux rules (draft for the enforcing step; not built, device is permissive)

What the keystone needs when SELinux enforces (2026-12-07, from the code, not yet from denials):

| Who | Does | Rule (system_ext private policy) |
|---|---|---|
| HY450Keystone (system uid, `system_app`) | sets `persist.display.keystone_*` | `set_prop(system_app, hy450_keystone_prop)` |
| surfaceflinger | reads them at boot | `get_prop(surfaceflinger, hy450_keystone_prop)` |
| HY450Keystone | binder transaction 1050/1051 to SurfaceFlinger | already allowed (`binder_call(system_app, surfaceflinger)` in AOSP) |
| HY450Keystone | reads `/sys/bus/iio/devices/iio:device*/{name,in_accel_*_raw}` | label the IIO nodes `sysfs_iio` (genfscon, vendor) + `allow system_app sysfs_iio:dir r_dir_perms; allow system_app sysfs_iio:file r_file_perms;` |

Files to add when enforcing is switched on (`SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += device/magcubic/hy450/keystone/sepolicy`):

`property.te`
```
type hy450_keystone_prop, property_type, system_property_type;
set_prop(system_app, hy450_keystone_prop)
get_prop(surfaceflinger, hy450_keystone_prop)
```

`property_contexts`
```
persist.display.keystone_ u:object_r:hy450_keystone_prop:s0 prefix
```

IIO label (vendor policy, `genfs_contexts`; the exact sysfs path comes from `ls -Z` on the device):
```
genfscon sysfs /devices/platform/soc/<twi1>/i2c-1/1-0018/iio:device0 u:object_r:sysfs_iio:s0
```
Confirm every line with the Stage-0 denial capture (`re/selinux/`) before enforcing.
