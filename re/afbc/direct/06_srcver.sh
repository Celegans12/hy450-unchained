. <project>/re/afbc/direct/env.sh
modinfo $K/drivers/gpu/drm/tiny/sun50i-h713-afbd.ko | grep srcversion
modinfo ~/build/h713/mainline/build/modroot.ecfeb92b/lib/modules/6.18.38/kernel/drivers/gpu/drm/tiny/sun50i-h713-afbd.ko | grep -E "srcversion|vermagic"
